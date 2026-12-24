import 'package:material_ui/material_ui.dart';
import '../services/color_calibration_service.dart';
import '../services/efficientnet_skin_classifier.dart';
import '../services/skin_tone_analyzer.dart';
import '../services/subtone_engine.dart';
import 'makeup_state.dart';
import 'psgan_transfer_models.dart';

/// 4 Aşamalı Yapay Zeka Hattı Raporu:
/// 1) ROI (Yüz Bölgesi Seçimi)
/// 2) CIE L*a*b* Algısal Renk Uzayı Dönüşümü
/// 3) EfficientNetB0 (Kaba Ton) + Subtone Engine (Alt Ton Motoru)
/// 4) PSGAN AR Makyaj Aktarımı
class AiPipelineReport {
  final bool isLiveCameraData;
  final List<String> roiZones;
  final Color sampledSkinColor;
  final LightingQuality lightingQuality;
  final LabColor labColor;
  final double itaAngle;
  final EfficientNetTonePrediction efficientNet;
  final SubtonePrediction subtone;
  final PsganMakeupStyle recommendedPsganStyle;
  final bool isPsganActive;

  const AiPipelineReport({
    required this.isLiveCameraData,
    required this.roiZones,
    required this.sampledSkinColor,
    required this.lightingQuality,
    required this.labColor,
    required this.itaAngle,
    required this.efficientNet,
    required this.subtone,
    required this.recommendedPsganStyle,
    required this.isPsganActive,
  });

  /// Mevcut [MakeupState] üzerinden 4 aşamalı canlı AI raporunu derler.
  factory AiPipelineReport.fromState(
    MakeupState state, {
    PsganMakeupStyle? activePsganStyle,
  }) {
    final liveSkin = state.skinAnalysis;
    final skin = liveSkin ?? SkinToneAnalyzer.sampleForLabel(state.skinToneLabel);

    final efficientNet = EfficientNetSkinClassifier.predict(
      lab: skin.labColor,
      itaAngle: skin.itaAngle,
    );
    final subtone = SubtoneEngine.analyze(skin.labColor);
    final recommendedPsgan = _matchPsganStyle(efficientNet, subtone);

    return AiPipelineReport(
      isLiveCameraData: liveSkin != null,
      roiZones: const ['ROI-1 Alın', 'ROI-2 Sol Yanak', 'ROI-3 Sağ Yanak', 'ROI-4 Çene'],
      sampledSkinColor: skin.averageSkinColor,
      lightingQuality: skin.lightingQuality,
      labColor: skin.labColor,
      itaAngle: skin.itaAngle,
      efficientNet: efficientNet,
      subtone: subtone,
      recommendedPsganStyle: activePsganStyle ?? recommendedPsgan,
      isPsganActive: activePsganStyle != null,
    );
  }

  /// EfficientNetB0 + Subtone Engine sonucuna göre en uyumlu PSGAN referans stilini seçer.
  static PsganMakeupStyle _matchPsganStyle(
    EfficientNetTonePrediction coarse,
    SubtonePrediction subtone,
  ) {
    final refs = PsganReferenceCatalog.studioReferences;
    switch (subtone.primary) {
      case SubtoneClass.cool:
        return coarse.coarseTone == CoarseSkinTone.deep
            ? refs[3] // Böğürtlen Gece
            : refs[1]; // Kore Glass Glow
      case SubtoneClass.warm:
        return refs[2]; // Altın Günbatımı
      case SubtoneClass.olive:
        return refs[5]; // Zümrüt Gala
      case SubtoneClass.neutral:
        return coarse.coarseTone == CoarseSkinTone.fair
            ? refs[4] // Clean Girl
            : refs[0]; // Kırmızı Halı
    }
  }
}
