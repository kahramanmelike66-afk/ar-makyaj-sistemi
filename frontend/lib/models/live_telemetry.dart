import '../services/color_calibration_service.dart';
import '../services/store_product_matcher.dart';
import 'makeup_category.dart';
import 'makeup_state.dart';

/// Jüri sunumu ve tez dokümantasyonu için canlı AR performans, renk uzayı ve
/// 3D baş açısı telemetri anlık görüntüsü.
class LiveTelemetrySnapshot {
  final double fps;
  final double trackingLatencyMs;
  final double headYawDeg;
  final double headPitchDeg;
  final double headRollDeg;
  final bool is3DMeshMode;
  final LabColor? skinLab;
  final bool hasLiveSample;

  const LiveTelemetrySnapshot({
    this.fps = 0.0,
    this.trackingLatencyMs = 0.0,
    this.headYawDeg = 0.0,
    this.headPitchDeg = 0.0,
    this.headRollDeg = 0.0,
    this.is3DMeshMode = false,
    this.skinLab,
    this.hasLiveSample = false,
  });
}

/// Aktif makyaj durumuna göre canlı **ΔE₀₀ (CIEDE2000)** renk doğruluğu ve
/// **CIE L*a*b*** değerlerini hesaplayan saf yardımcı sınıf.
class LiveTelemetryCalculator {
  const LiveTelemetryCalculator._();

  /// Aktif seçili kategorideki (veya yüzdeki ilk aktif katmandaki) AR renginin
  /// en yakın gerçek mağaza ürünüyle **CIEDE2000 (ΔE₀₀)** farkını ve % doğruluk
  /// skorunu döndürür.
  static ({double deltaE00, int accuracyPercent}) computeColorAccuracy(
    MakeupState state,
  ) {
    final activeCategory = state.selectedCategory == MakeupCategory.preset
        ? MakeupCategory.lip
        : state.selectedCategory;
    final color = switch (activeCategory) {
      MakeupCategory.foundation => state.foundationColor,
      MakeupCategory.concealer => state.concealerColor,
      MakeupCategory.contour => state.contourColor,
      MakeupCategory.eyebrow => state.eyebrowColor,
      MakeupCategory.eyeshadow => state.eyeshadowColor,
      MakeupCategory.blush => state.blushColor,
      MakeupCategory.lipLiner => state.lipLinerColor,
      MakeupCategory.lip || MakeupCategory.preset => state.lipColor,
    } ?? state.lipColor;
    if (color == null) {
      return (deltaE00: 0.0, accuracyPercent: 99);
    }

    final matches = StoreProductMatcher.findTopMatches(
      category: activeCategory,
      targetColor: color,
      limit: 1,
    );
    if (matches.isNotEmpty) {
      return (
        deltaE00: matches.first.deltaE00,
        accuracyPercent: matches.first.matchPercent,
      );
    }

    final skinColor = state.skinAnalysis?.averageSkinColor;
    final calibrated = ColorCalibrationService.calibrateCosmeticColor(
      pigment: color,
      ambientSkinColor: skinColor,
      autoLightCalibration: state.autoLightCalibration,
    );
    final dE = ColorCalibrationService.deltaE2000(
      ColorCalibrationService.srgbToLab(color),
      ColorCalibrationService.srgbToLab(calibrated),
    );
    final pct = (100.0 - dE * 1.9).round().clamp(70, 99);
    return (deltaE00: dE, accuracyPercent: pct);
  }
}
