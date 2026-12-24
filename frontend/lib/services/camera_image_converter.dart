import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

/// Hızlı ML Kit işleme için (gerekirse 2x küçültülmüş) [InputImage] ve
/// koordinatları orijinal dik görüntü boyutuna geri ölçekleme katsayısı.
class FastInputImage {
  final InputImage inputImage;
  final double coordinateScale;

  const FastInputImage({
    required this.inputImage,
    required this.coordinateScale,
  });
}

/// Android [CameraImage] karelerini Google ML Kit [InputImage] formatına
/// minimum gecikmeyle (yeniden kullanılabilir tampon + 2x hızlı alt-örnekleme)
/// dönüştüren yardımcı sınıf.
class CameraImageConverter {
  const CameraImageConverter._();

  /// Her karede ~460KB bellek ayırma ve GC duraklamasını önleyen yeniden
  /// kullanılabilir NV21 tamponu.
  static Uint8List? _reusableNv21;
  static Uint8List? _reusableFastNv21;

  static const Map<DeviceOrientation, int> _orientations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  /// Cihaz yönelimi ve kamera sensör açısına göre ML Kit döndürme değerini hesaplar.
  static InputImageRotation? computeRotation({
    required CameraDescription camera,
    required DeviceOrientation deviceOrientation,
  }) {
    final sensorOrientation = camera.sensorOrientation;
    final rotationCompensation = _orientations[deviceOrientation];
    if (rotationCompensation == null) return null;

    final int angle;
    if (camera.lensDirection == CameraLensDirection.front) {
      angle = (sensorOrientation + rotationCompensation) % 360;
    } else {
      angle = (sensorOrientation - rotationCompensation + 360) % 360;
    }

    return InputImageRotationValue.fromRawValue(angle);
  }

  /// Döndürme sonrası yüz koordinatlarının dayandığı dikleştirilmiş görüntü boyutunu verir.
  static Size uprightImageSize(CameraImage image, InputImageRotation rotation) {
    final w = image.width.toDouble();
    final h = image.height.toDouble();
    switch (rotation) {
      case InputImageRotation.rotation90deg:
      case InputImageRotation.rotation270deg:
        return Size(h, w);
      case InputImageRotation.rotation0deg:
      case InputImageRotation.rotation180deg:
        return Size(w, h);
    }
  }

  /// Android kamera karesini (NV21 veya YUV_420_888) [InputImage]'e dönüştürür.
  static InputImage? toInputImage({
    required CameraImage image,
    required CameraDescription camera,
    required DeviceOrientation deviceOrientation,
  }) {
    final rotation = computeRotation(
      camera: camera,
      deviceOrientation: deviceOrientation,
    );
    if (rotation == null) return null;
    return toInputImageWithRotation(image: image, rotation: rotation);
  }

  /// Belirli bir [InputImageRotation] değeriyle Android kamera karesini [InputImage]'e çevirir.
  static InputImage? toInputImageWithRotation({
    required CameraImage image,
    required InputImageRotation rotation,
  }) {
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == InputImageFormat.nv21 && image.planes.length == 1) {
      final plane = image.planes.first;
      return InputImage.fromBytes(
        bytes: plane.bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.nv21,
          bytesPerRow: plane.bytesPerRow,
        ),
      );
    }

    // Android CameraX 3 düzlemli YUV_420_888 döndürür;
    // ML Kit uyumluluğu için yüksek hızlı NV21 tamponuna kopyalıyoruz.
    if (image.planes.length == 3) {
      final nv21Bytes = _yuv420ToNv21Fast(image);
      return InputImage.fromBytes(
        bytes: nv21Bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.nv21,
          bytesPerRow: image.width,
        ),
      );
    }

    return null;
  }

  /// Canlı AR takibinde gecikmeyi minimuma indirmek için büyük kareleri
  /// (>= 480x360) 2x hızlı alt-örnekleyerek (4x daha az piksel, 4x daha küçük
  /// MethodChannel verisi) [FastInputImage] üretir. Kamera önizleme çözünürlüğü
  /// etkilenmez; koordinatlar `coordinateScale` ile birebir geri ölçeklenir.
  static FastInputImage? toFastInputImageWithRotation({
    required CameraImage image,
    required InputImageRotation rotation,
  }) {
    if (image.planes.length == 3 &&
        image.width >= 480 &&
        image.height >= 360) {
      final downW = (image.width >> 1) & ~1;
      final downH = (image.height >> 1) & ~1;
      if (downW >= 160 && downH >= 120) {
        final nv21Bytes = _yuv420ToNv21Downsample2x(image, downW, downH);
        return FastInputImage(
          inputImage: InputImage.fromBytes(
            bytes: nv21Bytes,
            metadata: InputImageMetadata(
              size: Size(downW.toDouble(), downH.toDouble()),
              rotation: rotation,
              format: InputImageFormat.nv21,
              bytesPerRow: downW,
            ),
          ),
          coordinateScale: 2.0,
        );
      }
    }

    final full = toInputImageWithRotation(image: image, rotation: rotation);
    if (full == null) return null;
    return FastInputImage(inputImage: full, coordinateScale: 1.0);
  }

  /// 3 düzlemli YUV_420_888 karesini doğrudan 2x küçük (yarı genişlik x yarı
  /// yükseklik) NV21 tamponuna yazar (zero-allocation).
  static Uint8List _yuv420ToNv21Downsample2x(
    CameraImage image,
    int dstW,
    int dstH,
  ) {
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];

    final ySize = dstW * dstH;
    final uvSize = ySize >> 1;
    final totalSize = ySize + uvSize;

    Uint8List? nv21 = _reusableFastNv21;
    if (nv21 == null || nv21.length != totalSize) {
      nv21 = Uint8List(totalSize);
      _reusableFastNv21 = nv21;
    }

    // 1) Y düzlemi: her 2. satır ve her 2. sütun
    final yBytes = yPlane.bytes;
    final yRowStride = yPlane.bytesPerRow;
    int dst = 0;
    for (int row = 0; row < dstH; row++) {
      final srcRowBase = (row << 1) * yRowStride;
      for (int col = 0; col < dstW; col++) {
        nv21[dst++] = yBytes[srcRowBase + (col << 1)];
      }
    }

    // 2) UV düzlemleri (NV21 = VU serpiştirilmiş): her 2. UV satır ve sütunu
    final uBytes = uPlane.bytes;
    final vBytes = vPlane.bytes;
    final uPixelStride = uPlane.bytesPerPixel ?? 1;
    final vPixelStride = vPlane.bytesPerPixel ?? 1;
    final uRowStride = uPlane.bytesPerRow;
    final vRowStride = vPlane.bytesPerRow;
    final uvH = dstH >> 1;
    final uvW = dstW >> 1;
    final vLen = vBytes.length;
    final uLen = uBytes.length;
    final vStep = vPixelStride << 1;
    final uStep = uPixelStride << 1;

    int uvDst = ySize;
    for (int row = 0; row < uvH; row++) {
      int vIdx = (row << 1) * vRowStride;
      int uIdx = (row << 1) * uRowStride;
      for (int col = 0; col < uvW; col++) {
        nv21[uvDst++] = vIdx < vLen ? vBytes[vIdx] : 128;
        nv21[uvDst++] = uIdx < uLen ? uBytes[uIdx] : 128;
        vIdx += vStep;
        uIdx += uStep;
      }
    }

    return nv21;
  }

  /// 3 düzlemli YUV_420_888 görüntüsünü tek düzlemli NV21 byte dizisine
  /// yüksek hızla (zero-allocation + blok kopyalama) çevirir.
  static Uint8List _yuv420ToNv21Fast(CameraImage image) {
    final width = image.width;
    final height = image.height;
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];

    final ySize = width * height;
    final uvSize = ySize >> 1;
    final totalSize = ySize + uvSize;

    Uint8List? nv21 = _reusableNv21;
    if (nv21 == null || nv21.length != totalSize) {
      nv21 = Uint8List(totalSize);
      _reusableNv21 = nv21;
    }

    final yBytes = yPlane.bytes;
    final yRowStride = yPlane.bytesPerRow;

    // 1) Y düzlemi hızlı kopyalama
    if (yRowStride == width && yBytes.length >= ySize) {
      nv21.setRange(0, ySize, yBytes, 0);
    } else {
      int dst = 0;
      for (int row = 0; row < height; row++) {
        nv21.setRange(dst, dst + width, yBytes, row * yRowStride);
        dst += width;
      }
    }

    // 2) UV düzlemleri hızlı NV21 (VU serpiştirilmiş) kopyalama
    final uBytes = uPlane.bytes;
    final vBytes = vPlane.bytes;
    final uPixelStride = uPlane.bytesPerPixel ?? 1;
    final vPixelStride = vPlane.bytesPerPixel ?? 1;
    final uRowStride = uPlane.bytesPerRow;
    final vRowStride = vPlane.bytesPerRow;

    // Birçok Android cihazında (Pixel/CameraX) vPlane zaten VU serpiştirilmiş
    // yarı-düzlemlidir (pixelStride == 2 ve rowStride == width): tek blok kopya!
    if (vPixelStride == 2 &&
        uPixelStride == 2 &&
        vRowStride == width &&
        vBytes.length >= uvSize - 1) {
      final copyLen = vBytes.length >= uvSize ? uvSize : uvSize - 1;
      nv21.setRange(ySize, ySize + copyLen, vBytes, 0);
      if (copyLen < uvSize && uBytes.isNotEmpty) {
        nv21[totalSize - 1] = uBytes[uBytes.length - 1];
      }
      return nv21;
    }

    final uvHeight = height >> 1;
    final uvWidth = width >> 1;
    final vLen = vBytes.length;
    final uLen = uBytes.length;
    int dstIndex = ySize;

    for (int row = 0; row < uvHeight; row++) {
      int vIdx = row * vRowStride;
      int uIdx = row * uRowStride;
      for (int col = 0; col < uvWidth; col++) {
        nv21[dstIndex++] = vIdx < vLen ? vBytes[vIdx] : 128;
        nv21[dstIndex++] = uIdx < uLen ? uBytes[uIdx] : 128;
        vIdx += vPixelStride;
        uIdx += uPixelStride;
      }
    }

    return nv21;
  }
}
