import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import '../models/makeup_category.dart';
import 'color_calibration_service.dart';
import 'store_product_matcher.dart';

/// Kameradan veya dergi/ürün fotoğrafından okutulan rengin tam teknik ve
/// e-ticaret eşleştirme raporu.
class ScannedColorReport {
  final Color color;
  final String hexCode;
  final String rgbText;
  final LabColor labColor;
  final StoreProductMatch? topMatch;
  final DupeComparison? dupeComparison;

  const ScannedColorReport({
    required this.color,
    required this.hexCode,
    required this.rgbText,
    required this.labColor,
    this.topMatch,
    this.dupeComparison,
  });
}

/// Gerçek dünyadaki bir rujun, kıyafetin veya dergi fotoğrafının rengini
/// canlı [CameraImage] merkezinden ya da galeri fotoğrafından okuyup
/// `#HEX / RGB / CIE L*a*b*` kodunu çıkaran ve mağaza ürünleriyle eşleştiren servis.
class ColorScannerService {
  const ColorScannerService._();

  /// Canlı [CameraImage] karesinin tam merkezindeki 5×5 piksel ızgarasından
  /// sensör gürültüsünü süzerek ortalama rengi okur.
  static Color? sampleCenterColorFromCameraImage({
    required CameraImage image,
    bool neutralizeYellowCast = true,
  }) {
    if (image.planes.isEmpty || image.width < 16 || image.height < 16) {
      return null;
    }

    final cx = image.width ~/ 2;
    final cy = image.height ~/ 2;
    final step = (image.width * 0.018).round().clamp(2, 10);

    double sumR = 0;
    double sumG = 0;
    double sumB = 0;
    int count = 0;

    for (int dy = -2; dy <= 2; dy++) {
      for (int dx = -2; dx <= 2; dx++) {
        final px = (cx + dx * step).clamp(0, image.width - 1);
        final py = (cy + dy * step).clamp(0, image.height - 1);
        final rgb = _sampleRgbAt(image, px, py);
        if (rgb != null) {
          sumR += rgb.$1;
          sumG += rgb.$2;
          sumB += rgb.$3;
          count++;
        }
      }
    }

    if (count == 0) return null;

    var color = Color.fromARGB(
      255,
      (sumR / count).round().clamp(0, 255),
      (sumG / count).round().clamp(0, 255),
      (sumB / count).round().clamp(0, 255),
    );

    if (neutralizeYellowCast) {
      final lab = ColorCalibrationService.srgbToLab(color);
      // Çok hafif sarı ampul kayması telafisi (ürünün kendi sıcak tonunu bozmadan)
      if (lab.b > 28.0 && lab.l > 45.0) {
        final adjusted = LabColor(lab.l, lab.a, lab.b - (lab.b - 28.0) * 0.25);
        color = ColorCalibrationService.labToSrgb(adjusted);
      }
    }

    return color;
  }

  /// Galeri / dergi / ürün fotoğrafından merkezdeki baskın rengi çıkarır
  /// (arka plan saf beyaz/siyah pikselleri eler).
  static Color? extractColorFromImageBytes(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null || decoded.width < 4 || decoded.height < 4) return null;

    final startX = (decoded.width * 0.30).round();
    final endX = (decoded.width * 0.70).round().clamp(startX + 1, decoded.width);
    final startY = (decoded.height * 0.30).round();
    final endY = (decoded.height * 0.70).round().clamp(startY + 1, decoded.height);

    final stepX = ((endX - startX) / 14).round().clamp(1, 32);
    final stepY = ((endY - startY) / 14).round().clamp(1, 32);

    double sumR = 0;
    double sumG = 0;
    double sumB = 0;
    double weightSum = 0;

    for (int y = startY; y < endY; y += stepY) {
      for (int x = startX; x < endX; x += stepX) {
        final p = decoded.getPixel(x, y);
        final r = p.r.toDouble();
        final g = p.g.toDouble();
        final b = p.b.toDouble();
        final lum = 0.299 * r + 0.587 * g + 0.114 * b;
        final maxC = r > g ? (r > b ? r : b) : (g > b ? g : b);
        final minC = r < g ? (r < b ? r : b) : (g < b ? g : b);
        final sat = maxC > 0 ? (maxC - minC) / maxC : 0.0;

        // Saf beyaz/parlama veya tam karanlık pikselleri baskıla
        final isExtremeBg = (lum > 242 && sat < 0.08) || (lum < 12 && sat < 0.12);
        final w = isExtremeBg ? 0.05 : (0.55 + sat * 1.45);
        sumR += r * w;
        sumG += g * w;
        sumB += b * w;
        weightSum += w;
      }
    }

    if (weightSum <= 0) return null;
    return Color.fromARGB(
      255,
      (sumR / weightSum).round().clamp(0, 255),
      (sumG / weightSum).round().clamp(0, 255),
      (sumB / weightSum).round().clamp(0, 255),
    );
  }

  /// Okutulan bir rengin `#HEX`, `RGB`, `CIE L*a*b*`, #1 mağaza eşleşmesi ve
  /// Dupe karşılaştırma özetini tek pakette üretir.
  static ScannedColorReport buildReport({
    required Color color,
    required MakeupCategory category,
  }) {
    final targetCat =
        category == MakeupCategory.preset ? MakeupCategory.lip : category;
    final top = StoreProductMatcher.findTopMatches(
      category: targetCat,
      targetColor: color,
      limit: 1,
    );
    final dupe = StoreProductMatcher.findDupeComparison(
      category: targetCat,
      targetColor: color,
    );
    return ScannedColorReport(
      color: color,
      hexCode: StoreProductMatcher.colorToHex(color),
      rgbText: StoreProductMatcher.colorToRgbText(color),
      labColor: ColorCalibrationService.srgbToLab(color),
      topMatch: top.isNotEmpty ? top.first : null,
      dupeComparison: dupe,
    );
  }

  static (double, double, double)? _sampleRgbAt(
    CameraImage image,
    int x,
    int y,
  ) {
    if (image.planes.length >= 3) {
      final yPlane = image.planes[0];
      final uPlane = image.planes[1];
      final vPlane = image.planes[2];

      final yIdx = y * yPlane.bytesPerRow + x;
      if (yIdx < 0 || yIdx >= yPlane.bytes.length) return null;

      final uvRow = y >> 1;
      final uvCol = x >> 1;
      final uPixelStride = uPlane.bytesPerPixel ?? 1;
      final vPixelStride = vPlane.bytesPerPixel ?? 1;
      final uIdx = uvRow * uPlane.bytesPerRow + uvCol * uPixelStride;
      final vIdx = uvRow * vPlane.bytesPerRow + uvCol * vPixelStride;
      if (uIdx < 0 ||
          uIdx >= uPlane.bytes.length ||
          vIdx < 0 ||
          vIdx >= vPlane.bytes.length) {
        return null;
      }

      final yVal = yPlane.bytes[yIdx].toDouble();
      final uVal = uPlane.bytes[uIdx].toDouble() - 128.0;
      final vVal = vPlane.bytes[vIdx].toDouble() - 128.0;

      final r = (yVal + 1.402 * vVal).clamp(0.0, 255.0);
      final g = (yVal - 0.344136 * uVal - 0.714136 * vVal).clamp(0.0, 255.0);
      final b = (yVal + 1.772 * uVal).clamp(0.0, 255.0);
      return (r, g, b);
    }

    // Tek düzlemli BGRA8888 / NV21 fallback
    final p0 = image.planes.first;
    final ySize = image.width * image.height;
    if (p0.bytes.length >= ySize + (ySize >> 1)) {
      final yIdx = y * p0.bytesPerRow + x;
      final uvIdx = ySize + (y >> 1) * image.width + ((x >> 1) << 1);
      if (yIdx < 0 || yIdx >= p0.bytes.length || uvIdx + 1 >= p0.bytes.length) {
        return null;
      }
      final yVal = p0.bytes[yIdx].toDouble();
      final vVal = p0.bytes[uvIdx].toDouble() - 128.0;
      final uVal = p0.bytes[uvIdx + 1].toDouble() - 128.0;
      final r = (yVal + 1.402 * vVal).clamp(0.0, 255.0);
      final g = (yVal - 0.344136 * uVal - 0.714136 * vVal).clamp(0.0, 255.0);
      final b = (yVal + 1.772 * uVal).clamp(0.0, 255.0);
      return (r, g, b);
    }

    return null;
  }
}
