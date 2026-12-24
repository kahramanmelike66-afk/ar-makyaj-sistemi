import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../models/face_makeup_geometry.dart';
import '../models/style_context.dart';
import 'color_calibration_service.dart';

/// Kameradan canlı algılanan üst kıyafet rengi ve katalog eşleşmesi.
class DetectedOutfitResult {
  final Color sampledColor;
  final OutfitColorOption matchedOption;
  final double matchConfidence; // 0.0 - 1.0
  final int sampleCount;

  const DetectedOutfitResult({
    required this.sampledColor,
    required this.matchedOption,
    required this.matchConfidence,
    required this.sampleCount,
  });

  int get confidencePercent => (matchConfidence * 100).round().clamp(50, 99);
}

/// Canlı kamera görüntüsünde yüzün hemen altındaki omuz/göğüs (üst kıyafet)
/// bölgesinden piksel örnekleyip boyun ten rengini eleyerek kullanıcının
/// kıyafet rengini **CIE L*a*b* + CIEDE2000** ile otomatik algılayan servis.
class OutfitColorDetector {
  const OutfitColorDetector._();

  /// Canlı [CameraImage] karesinde yüz kutusunun altındaki kıyafet bölgesini
  /// tarayıp en yakın kombin rengini döndürür.
  static DetectedOutfitResult? detectFromCameraImage({
    required CameraImage image,
    required InputImageRotation rotation,
    required FaceMakeupGeometry geometry,
    Color? skinReferenceColor,
  }) {
    final box = geometry.boundingBox;
    final upright = geometry.imageSize;
    if (box.width < 20 || box.height < 20) return null;

    // Çene altı boynu atlayıp üst kıyafet / omuz bandına odaklan
    final yStart = box.bottom + box.height * 0.34;
    final yEnd = box.bottom + box.height * 0.78;
    if (yStart >= upright.height - 6) return null;

    final clampedYEnd = yEnd.clamp(yStart + 4, upright.height - 2);
    final xStart = (box.center.dx - box.width * 0.48).clamp(2.0, upright.width - 3);
    final xEnd = (box.center.dx + box.width * 0.48).clamp(xStart + 4, upright.width - 2);

    final skinLab = skinReferenceColor != null
        ? ColorCalibrationService.srgbToLab(skinReferenceColor)
        : null;

    double sumR = 0;
    double sumG = 0;
    double sumB = 0;
    int validCount = 0;

    // 5x3 düzenli örnekleme ızgarası
    const cols = 5;
    const rows = 3;
    for (int r = 0; r < rows; r++) {
      final fy = rows == 1 ? 0.5 : r / (rows - 1);
      final uy = yStart + (clampedYEnd - yStart) * fy;
      for (int c = 0; c < cols; c++) {
        final fx = cols == 1 ? 0.5 : c / (cols - 1);
        final ux = xStart + (xEnd - xStart) * fx;

        final raw = _uprightToRawPixel(
          uprightPoint: Offset(ux, uy),
          rawWidth: image.width,
          rawHeight: image.height,
          rotation: rotation,
        );
        final px = raw.dx.round().clamp(0, image.width - 1);
        final py = raw.dy.round().clamp(0, image.height - 1);
        final rgb = _sampleRgbAt(image, px, py);
        if (rgb == null) continue;

        final sampleColor = Color.fromARGB(
          255,
          rgb.$1.round(),
          rgb.$2.round(),
          rgb.$3.round(),
        );

        // Boyun/ten piksellerini CIEDE2000 ile filtrele ki kıyafet rengi bozulmasın
        if (skinLab != null) {
          final sampleLab = ColorCalibrationService.srgbToLab(sampleColor);
          final dE = ColorCalibrationService.deltaE2000(sampleLab, skinLab);
          if (dE < 13.0) continue;
        }

        sumR += rgb.$1;
        sumG += rgb.$2;
        sumB += rgb.$3;
        validCount++;
      }
    }

    if (validCount < 3) return null;

    final avgColor = Color.fromARGB(
      255,
      (sumR / validCount).round().clamp(0, 255),
      (sumG / validCount).round().clamp(0, 255),
      (sumB / validCount).round().clamp(0, 255),
    );
    return matchColor(avgColor, sampleCount: validCount);
  }

  /// Ölçülen kıyafet rengini **CIEDE2000 (ΔE00)** ile katalogtaki 16 kombin
  /// renginden en yakınıyla eşleştirir (saf & birim test edilebilir).
  static DetectedOutfitResult matchColor(
    Color sampledColor, {
    int sampleCount = 15,
  }) {
    final sampleLab = ColorCalibrationService.srgbToLab(sampledColor);

    OutfitColorOption best = StyleContextCatalog.outfitColors.first;
    double bestDeltaE = double.infinity;

    for (final option in StyleContextCatalog.outfitColors) {
      final optLab = ColorCalibrationService.srgbToLab(option.color);
      var dE = ColorCalibrationService.deltaE2000(sampleLab, optLab);

      // Çok düşük kromalı (nötr) kıyafetlerde nötr adaylara hafif öncelik ver
      if (sampleLab.chroma < 9.0 && option.isNeutral) {
        dE *= 0.88;
      }

      if (dE < bestDeltaE) {
        bestDeltaE = dE;
        best = option;
      }
    }

    final confidence = (1.0 - (bestDeltaE / 55.0)).clamp(0.55, 0.98);
    return DetectedOutfitResult(
      sampledColor: sampledColor,
      matchedOption: best,
      matchConfidence: confidence,
      sampleCount: sampleCount,
    );
  }

  static Offset _uprightToRawPixel({
    required Offset uprightPoint,
    required int rawWidth,
    required int rawHeight,
    required InputImageRotation rotation,
  }) {
    final x = uprightPoint.dx;
    final y = uprightPoint.dy;

    switch (rotation) {
      case InputImageRotation.rotation0deg:
        return Offset(x, y);
      case InputImageRotation.rotation90deg:
        return Offset(y, rawHeight - 1 - x);
      case InputImageRotation.rotation180deg:
        return Offset(rawWidth - 1 - x, rawHeight - 1 - y);
      case InputImageRotation.rotation270deg:
        return Offset(rawWidth - 1 - y, x);
    }
  }

  static (double, double, double)? _sampleRgbAt(
    CameraImage image,
    int x,
    int y,
  ) {
    if (image.planes.isEmpty) return null;

    int yVal;
    int uVal;
    int vVal;

    if (image.planes.length == 1) {
      final bytes = image.planes.first.bytes;
      final yIndex = y * image.width + x;
      final uvOffset = image.width * image.height;
      final uvIndex = uvOffset + (y ~/ 2) * image.width + (x & ~1);
      if (yIndex >= bytes.length || uvIndex + 1 >= bytes.length) return null;
      yVal = bytes[yIndex];
      vVal = bytes[uvIndex];
      uVal = bytes[uvIndex + 1];
    } else if (image.planes.length >= 3) {
      final yPlane = image.planes[0];
      final uPlane = image.planes[1];
      final vPlane = image.planes[2];
      final yIndex = y * yPlane.bytesPerRow + x;
      final uvRow = y ~/ 2;
      final uvCol = x ~/ 2;
      final uPixelStride = uPlane.bytesPerPixel ?? 1;
      final vPixelStride = vPlane.bytesPerPixel ?? 1;
      final uIndex = uvRow * uPlane.bytesPerRow + uvCol * uPixelStride;
      final vIndex = uvRow * vPlane.bytesPerRow + uvCol * vPixelStride;
      if (yIndex >= yPlane.bytes.length ||
          uIndex >= uPlane.bytes.length ||
          vIndex >= vPlane.bytes.length) {
        return null;
      }
      yVal = yPlane.bytes[yIndex];
      uVal = uPlane.bytes[uIndex];
      vVal = vPlane.bytes[vIndex];
    } else {
      return null;
    }

    final u = uVal - 128;
    final v = vVal - 128;
    final r = (yVal + 1.402 * v).clamp(0.0, 255.0);
    final g = (yVal - 0.344136 * u - 0.714136 * v).clamp(0.0, 255.0);
    final b = (yVal + 1.772 * u).clamp(0.0, 255.0);
    return (r, g, b);
  }
}
