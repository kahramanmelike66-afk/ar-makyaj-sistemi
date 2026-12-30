import 'dart:math' as math;
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../models/face_makeup_geometry.dart';
import '../models/seasonal_color_profile.dart';
import 'color_calibration_service.dart';
import 'contrast_color_analyzer.dart';
import 'skin_health_analyzer.dart';

/// Ortam ışığının cilt alt tonu analizi için yeterlilik düzeyi.
enum LightingQuality {
  ideal,
  tooDim,
  tooBright;

  String get label {
    switch (this) {
      case LightingQuality.ideal:
        return 'İdeal Işık';
      case LightingQuality.tooDim:
        return 'Ortam Biraz Loş';
      case LightingQuality.tooBright:
        return 'Işık Çok Parlak';
    }
  }
}

/// CIE L*a*b* ve ITA° tabanlı kapsamlı cilt derinliği ve alt ton analiz sonucu.
class SkinToneResult {
  final String toneDepth;
  final String undertone;
  final String seasonType;
  final double averageLuminance;
  final Color averageSkinColor;
  final LabColor labColor;

  /// Dermatolojik Individual Typology Angle (ITA°) değeri.
  final double itaAngle;

  /// Görsel skala için alt ton sıcaklık skoru (-1.0 soğuk .. 0.0 nötr .. +1.0 sıcak).
  final double warmthScore;

  final LightingQuality lightingQuality;

  /// 4 Mevsim Renk Analizi (Warm Spring / Cool Summer / Warm Autumn / Cool Winter) profili.
  final SeasonalColorProfile? matchedSeason;

  /// 4 ROI bölgesinden hesaplanan AI Cilt Sağlığı & Doku Dengesi raporu.
  final SkinHealthReport? healthReport;

  /// Ten – Göz – Kaş/Saç açıklık farkı (`ΔL*`) ve CIE L*C*h° kontrast rengi raporu.
  final ContrastColorReport? contrastReport;

  const SkinToneResult({
    required this.toneDepth,
    required this.undertone,
    required this.seasonType,
    required this.averageLuminance,
    required this.averageSkinColor,
    required this.labColor,
    required this.itaAngle,
    required this.warmthScore,
    required this.lightingQuality,
    this.matchedSeason,
    this.healthReport,
    this.contrastReport,
  });

  SeasonalColorProfile get seasonalProfile =>
      matchedSeason ??
      SeasonalColorAnalyzer.classify(
        lab: labColor,
        undertone: undertone,
        luminance: averageLuminance,
      );

  /// 12 Mevsim Armocromia alt tipi (`Soft Summer`, `Deep Autumn`, `Light Spring` vb.).
  Armocromia12Profile get armocromia12 =>
      SeasonalColorAnalyzer.classify12Season(
        lab: labColor,
        undertone: undertone,
        luminance: averageLuminance,
      );

  /// Canlı 4-bölge ölçümü varsa onu, yoksa tekil CIE Lab tahminini döndürür.
  SkinHealthReport get effectiveHealthReport =>
      healthReport ?? SkinHealthAnalyzer.estimateFromSingleLab(labColor);

  /// Canlı göz/kaş örneklemesi varsa onu, yoksa cilt tonundan türetilmiş kontrast raporunu döndürür.
  ContrastColorReport get effectiveContrastReport =>
      contrastReport ??
      ContrastColorAnalyzer.analyze(
        skinColor: averageSkinColor,
        skinLab: labColor,
        undertone: undertone,
      );

  String get displayLabel => '$toneDepth · $undertone';
}

/// Kamera karesindeki 4 yüz bölgesinden (sol yanak, sağ yanak, alın, çene)
/// piksel örnekleyerek CIE L*a*b* ve ITA° ile cilt derinliği, alt ton ve
/// mevsimsel renk analizi yapan servis.
class SkinToneAnalyzer {
  const SkinToneAnalyzer._();

  /// Bir [CameraImage] karesinde algılanan yüzün 4 anatomik bölgesinden
  /// (yanaklar, alın, çene) renk örnekleri alıp cilt alt tonunu analiz eder.
  static SkinToneResult? analyzeFromCameraImage({
    required CameraImage image,
    required InputImageRotation rotation,
    required FaceMakeupGeometry geometry,
  }) {
    final box = geometry.boundingBox;
    final samplePoints = <Offset>[
      if (geometry.leftCheekCenter != null) geometry.leftCheekCenter!,
      if (geometry.rightCheekCenter != null) geometry.rightCheekCenter!,
      // Alın merkezi
      Offset(box.center.dx, box.top + box.height * 0.22),
      // Çene bölgesi
      Offset(box.center.dx, box.top + box.height * 0.84),
    ];

    if (samplePoints.isEmpty) return null;

    double sumR = 0;
    double sumG = 0;
    double sumB = 0;
    int count = 0;
    final labSamples = <LabColor>[];

    for (final pt in samplePoints) {
      final raw = _uprightToRawPixel(
        uprightPoint: pt,
        rawWidth: image.width,
        rawHeight: image.height,
        rotation: rotation,
      );
      if (raw == null) continue;

      // Her bölge etrafında 3x3 örnekleme yaparak sensör gürültüsünü azalt.
      for (int dy = -4; dy <= 4; dy += 4) {
        for (int dx = -4; dx <= 4; dx += 4) {
          final px = (raw.dx.round() + dx).clamp(0, image.width - 1);
          final py = (raw.dy.round() + dy).clamp(0, image.height - 1);
          final rgb = _sampleRgbAt(image, px, py);
          if (rgb != null) {
            sumR += rgb.$1;
            sumG += rgb.$2;
            sumB += rgb.$3;
            count++;
            labSamples.add(
              ColorCalibrationService.srgbToLab(
                Color.fromARGB(
                  255,
                  rgb.$1.round().clamp(0, 255),
                  rgb.$2.round().clamp(0, 255),
                  rgb.$3.round().clamp(0, 255),
                ),
              ),
            );
          }
        }
      }
    }

    if (count == 0) return null;
    final baseResult = classifyRgb(sumR / count, sumG / count, sumB / count);
    final health = SkinHealthAnalyzer.analyzeFromLabSamples(labSamples);

    // Yüz kontrast analizi için canlı göz ve kaş/saç rengi örneklemesi
    Color? averageColorAt(List<Offset> points, {int radius = 3}) {
      double sr = 0;
      double sg = 0;
      double sb = 0;
      int n = 0;
      for (final pt in points) {
        final raw = _uprightToRawPixel(
          uprightPoint: pt,
          rawWidth: image.width,
          rawHeight: image.height,
          rotation: rotation,
        );
        if (raw == null) continue;
        for (int dy = -radius; dy <= radius; dy += radius) {
          for (int dx = -radius; dx <= radius; dx += radius) {
            final px = (raw.dx.round() + dx).clamp(0, image.width - 1);
            final py = (raw.dy.round() + dy).clamp(0, image.height - 1);
            final rgb = _sampleRgbAt(image, px, py);
            if (rgb != null) {
              sr += rgb.$1;
              sg += rgb.$2;
              sb += rgb.$3;
              n++;
            }
          }
        }
      }
      if (n == 0) return null;
      return Color.fromARGB(
        255,
        (sr / n).round().clamp(0, 255),
        (sg / n).round().clamp(0, 255),
        (sb / n).round().clamp(0, 255),
      );
    }

    Offset? centroidOf(List<Offset> contour) {
      if (contour.isEmpty) return null;
      double x = 0;
      double y = 0;
      for (final p in contour) {
        x += p.dx;
        y += p.dy;
      }
      return Offset(x / contour.length, y / contour.length);
    }

    final eyePoints = <Offset>[
      ?centroidOf(geometry.leftEye),
      ?centroidOf(geometry.rightEye),
    ];
    final hairBrowPoints = <Offset>[
      ?centroidOf(geometry.leftEyebrowTop),
      ?centroidOf(geometry.rightEyebrowTop),
      Offset(box.center.dx, box.top + box.height * 0.06),
    ];

    final contrastReport = ContrastColorAnalyzer.analyze(
      skinColor: baseResult.averageSkinColor,
      skinLab: baseResult.labColor,
      undertone: baseResult.undertone,
      eyeColor: averageColorAt(eyePoints),
      hairBrowColor: averageColorAt(hairBrowPoints),
    );

    return SkinToneResult(
      toneDepth: baseResult.toneDepth,
      undertone: baseResult.undertone,
      seasonType: baseResult.seasonType,
      averageLuminance: baseResult.averageLuminance,
      averageSkinColor: baseResult.averageSkinColor,
      labColor: baseResult.labColor,
      itaAngle: baseResult.itaAngle,
      warmthScore: baseResult.warmthScore,
      lightingQuality: baseResult.lightingQuality,
      matchedSeason: baseResult.matchedSeason,
      healthReport: health,
      contrastReport: contrastReport,
    );
  }

  /// Ortalama RGB değerlerinden CIE L*a*b* + ITA° kullanarak cilt derinliği,
  /// alt ton (Soğuk / Nötr / Sıcak / Zeytin) ve mevsimsel renk tipini belirler.
  static SkinToneResult classifyRgb(double r, double g, double b) {
    final cr = r.clamp(0.0, 255.0);
    final cg = g.clamp(0.0, 255.0);
    final cb = b.clamp(0.0, 255.0);

    final skinColor = Color.fromARGB(255, cr.round(), cg.round(), cb.round());
    final lab = ColorCalibrationService.srgbToLab(skinColor);
    final luminance = 0.2126 * cr + 0.7152 * cg + 0.0722 * cb;

    // Dermatolojik ITA° (Individual Typology Angle):
    // ITA° = atan((L* - 50) / b*) * 180 / pi
    final safeB = lab.b.abs() < 0.5 ? (lab.b >= 0 ? 0.5 : -0.5) : lab.b;
    final ita = math.atan((lab.l - 50.0) / safeB) * 180.0 / math.pi;

    // Cilt derinliği (parlaklık + ITA° birleşimi)
    final String toneDepth;
    if (luminance >= 185) {
      toneDepth = 'Açık Ten';
    } else if (luminance >= 145) {
      toneDepth = 'Buğday Ten';
    } else if (luminance >= 105) {
      toneDepth = 'Kumral / Bronz';
    } else {
      toneDepth = 'Esmer Ten';
    }

    // Alt ton sınıflandırması (CIE Lab a* kırmızı-yeşil vs b* sarı-mavi dengesi)
    // - Zeytin (Olive): sarı b* belirgin (>= 13), kırmızı a* belirgin düşük (<= 6.5)
    // - Sıcak (Warm): b* görece yüksek ve (b* - a*) belirgin pozitif
    // - Soğuk (Cool): pembe/mavi baskın (b* düşük veya a* >= b* - 1)
    // - Nötr (Neutral): dengeli ara bölge
    final double diffBA = lab.b - lab.a;
    final String undertone;
    final double normalizedWarmth;

    if (lab.b >= 13.0 && lab.a <= 6.5 && diffBA >= 8.0) {
      undertone = 'Zeytin Alt Ton';
      normalizedWarmth = 0.35;
    } else if (diffBA >= 8.0 || (lab.b >= 19.0 && diffBA >= 4.0)) {
      undertone = 'Sıcak Alt Ton';
      normalizedWarmth = ((diffBA - 4.0) / 16.0).clamp(0.35, 1.0);
    } else if (diffBA <= 1.5 || lab.b <= 7.0) {
      undertone = 'Soğuk Alt Ton';
      normalizedWarmth = ((diffBA - 3.5) / 14.0).clamp(-1.0, -0.35);
    } else {
      undertone = 'Nötr Alt Ton';
      normalizedWarmth = ((diffBA - 4.5) / 12.0).clamp(-0.30, 0.30);
    }

    // 4 Mevsim Renk Analizi (Warm Spring / Cool Summer / Warm Autumn / Cool Winter)
    final seasonal = SeasonalColorAnalyzer.classify(
      lab: lab,
      undertone: undertone,
      luminance: luminance,
    );
    final seasonType = seasonal.displayTitle;

    // Ortam ışık kalitesi kontrolü
    final LightingQuality lighting;
    if (luminance < 72) {
      lighting = LightingQuality.tooDim;
    } else if (luminance > 230) {
      lighting = LightingQuality.tooBright;
    } else {
      lighting = LightingQuality.ideal;
    }

    return SkinToneResult(
      toneDepth: toneDepth,
      undertone: undertone,
      seasonType: seasonType,
      averageLuminance: luminance,
      averageSkinColor: skinColor,
      labColor: lab,
      itaAngle: ita,
      warmthScore: normalizedWarmth,
      lightingQuality: lighting,
      matchedSeason: seasonal,
    );
  }

  /// Python backend'den (`POST /api/analyze-cielab-base64`) dönen CIE L*a*b*
  /// ve alt ton bilgisini tam bir [SkinToneResult] nesnesine dönüştürür.
  static SkinToneResult fromBackendLab({
    required LabColor lab,
    required String backendUndertone,
  }) {
    final srgb = ColorCalibrationService.labToSrgb(lab);
    final base = classifyRgb(srgb.r * 255.0, srgb.g * 255.0, srgb.b * 255.0);
    final normalized = backendUndertone.toLowerCase();
    final String? overrideUndertone = switch (normalized) {
      'soguk' || 'soğuk' => 'Soğuk Alt Ton',
      'sicak' || 'sıcak' => 'Sıcak Alt Ton',
      'notr' || 'nötr' => 'Nötr Alt Ton',
      'zeytin' => 'Zeytin Alt Ton',
      _ => null,
    };
    if (overrideUndertone == null) return base;

    final seasonal = SeasonalColorAnalyzer.classify(
      lab: lab,
      undertone: overrideUndertone,
      luminance: base.averageLuminance,
    );
    return SkinToneResult(
      toneDepth: base.toneDepth,
      undertone: overrideUndertone,
      seasonType: seasonal.displayTitle,
      averageLuminance: base.averageLuminance,
      averageSkinColor: base.averageSkinColor,
      labColor: lab,
      itaAngle: base.itaAngle,
      warmthScore: base.warmthScore,
      lightingQuality: base.lightingQuality,
      matchedSeason: seasonal,
      healthReport: base.healthReport,
    );
  }

  /// Demo veya manuel test için etiket üzerinden örnek bir [SkinToneResult] üretir.
  static SkinToneResult sampleForLabel(String label) {
    final lower = label.toLowerCase();
    if (lower.contains('zeytin')) {
      return classifyRgb(172, 155, 116);
    }
    if (lower.contains('soğuk')) {
      return classifyRgb(220, 194, 196);
    }
    if (lower.contains('esmer')) {
      return classifyRgb(118, 86, 66);
    }
    if (lower.contains('sıcak')) {
      return classifyRgb(198, 162, 124);
    }
    return classifyRgb(178, 146, 126);
  }

  static Offset? _uprightToRawPixel({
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

  static (double, double, double)? _sampleRgbAt(CameraImage image, int x, int y) {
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
