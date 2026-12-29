import 'package:material_ui/material_ui.dart';
import '../services/face_shape_analyzer.dart';
import '../services/outfit_color_detector.dart';
import '../services/skin_tone_analyzer.dart';
import 'face_expression.dart';
import 'lighting_simulation.dart';
import 'makeup_category.dart';
import 'makeup_palette.dart';
import 'makeup_texture.dart';

/// Cilt tonu analizinin yaşam döngüsü durumu.
enum SkinAnalysisStatus {
  idle,
  analyzing,
  ready,
}

/// AR makyaj oturumunun anlık durumunu tutan değişmez (immutable) model.
class MakeupState {
  final MakeupCategory selectedCategory;

  /// Seçili renkler (`null` ise ilgili makyaj katmanı kapalıdır).
  final Color? foundationColor;
  final Color? concealerColor;
  final Color? contourColor;
  final Color? eyebrowColor;
  final Color? eyeshadowColor;
  final Color? blushColor;
  final Color? lipLinerColor;
  final Color? lipColor;

  /// Her katman için ayrı yoğunluk değerleri (0.0 - 1.0).
  final double foundationIntensity;
  final double concealerIntensity;
  final double contourIntensity;
  final double eyebrowIntensity;
  final double eyeshadowIntensity;
  final double blushIntensity;
  final double lipLinerIntensity;
  final double lipIntensity;

  /// Hazır stil modunda genel yoğunluk çarpanı (0.0 - 1.0).
  final double presetIntensity;
  final String? selectedPresetId;

  /// Öncesi/Sonrası karşılaştırması için orijinal görüntüyü gösterme bayrağı.
  final bool showOriginal;

  /// Bölünmüş ekran (kaydırmalı Öncesi/Sonrası) karşılaştırma modu.
  final bool splitCompareMode;
  final double splitPosition; // 0.1 - 0.9

  /// Cilt tonu analiz durumu, etiketi ve detaylı CIE Lab/ITA° analiz sonucu.
  final SkinAnalysisStatus analysisStatus;
  final String skinToneLabel;
  final SkinToneResult? skinAnalysis;

  /// Canlı kamerada yüz algılanıp algılanmadığı.
  final bool faceDetected;

  /// İsteğe bağlı yüz kontur kılavuz çizgisi (3D 468 Nokta Mesh).
  final bool showFaceGuides;

  /// Aşama 1: Kamerada canlı 4 bölgeli ROI (Alın, Yanaklar, Çene) kutularını göster.
  final bool showRoiOverlay;

  /// Canlı ortam ışığı simülatörü modu (Doğal / Gün / Ofis / Akşam / Flaş).
  final LightingMode lightingMode;

  /// Evdeki sarı ampulün cildi ve makyajı yanıltmasını önleyen otomatik ışık kalibrasyonu.
  final bool autoLightCalibration;

  /// Ruj, göz farı ve allık için canlı yüzey dokusu (Mat / Parlak / Simli).
  final MakeupTexture lipTexture;
  final MakeupTexture eyeshadowTexture;
  final MakeupTexture blushTexture;

  /// ML Kit yüz ovalinden analiz edilen yüz şekli ve kişisel allık profili.
  final FaceShapeResult? faceShapeResult;

  /// 468 nokta 3D Face Mesh mimik analiz sonucu.
  final FacialExpressionResult? faceExpression;

  /// Canlı kameradan otomatik algılanan üst kıyafet rengi.
  final DetectedOutfitResult? detectedOutfit;

  const MakeupState({
    this.selectedCategory = MakeupCategory.lip,
    this.foundationColor,
    this.concealerColor,
    this.contourColor,
    this.eyebrowColor,
    this.eyeshadowColor,
    this.blushColor,
    this.lipLinerColor,
    this.lipColor = const Color(0xFFAF5762),
    this.foundationIntensity = 0.40,
    this.concealerIntensity = 0.45,
    this.contourIntensity = 0.42,
    this.eyebrowIntensity = 0.45,
    this.eyeshadowIntensity = 0.45,
    this.blushIntensity = 0.45,
    this.lipLinerIntensity = 0.50,
    this.lipIntensity = 0.60,
    this.presetIntensity = 0.75,
    this.selectedPresetId,
    this.showOriginal = false,
    this.splitCompareMode = false,
    this.splitPosition = 0.5,
    this.analysisStatus = SkinAnalysisStatus.idle,
    this.skinToneLabel = 'Cilt tonu bekleniyor',
    this.skinAnalysis,
    this.faceDetected = false,
    this.showFaceGuides = false,
    this.showRoiOverlay = false,
    this.lightingMode = LightingMode.natural,
    this.autoLightCalibration = true,
    this.lipTexture = MakeupTexture.matte,
    this.eyeshadowTexture = MakeupTexture.matte,
    this.blushTexture = MakeupTexture.matte,
    this.faceShapeResult,
    this.faceExpression,
    this.detectedOutfit,
  });

  /// Aktif seçili kategoride doku kontrolünün (Mat / Parlak / Simli) desteklenip desteklenmediği.
  bool get supportsTextureControl =>
      selectedCategory == MakeupCategory.lip ||
      selectedCategory == MakeupCategory.eyeshadow ||
      selectedCategory == MakeupCategory.blush;

  /// Aktif seçili kategorinin yüzey dokusu.
  MakeupTexture get activeTexture {
    switch (selectedCategory) {
      case MakeupCategory.lip:
        return lipTexture;
      case MakeupCategory.eyeshadow:
        return eyeshadowTexture;
      case MakeupCategory.blush:
        return blushTexture;
      default:
        return MakeupTexture.matte;
    }
  }

  /// Aktif kategorinin yüzey dokusunu (Mat / Parlak / Simli) günceller.
  MakeupState withActiveTexture(MakeupTexture texture) {
    switch (selectedCategory) {
      case MakeupCategory.lip:
        return copyWith(lipTexture: texture, showOriginal: false);
      case MakeupCategory.eyeshadow:
        return copyWith(eyeshadowTexture: texture, showOriginal: false);
      case MakeupCategory.blush:
        return copyWith(blushTexture: texture, showOriginal: false);
      default:
        return this;
    }
  }

  /// Aktif seçili kategorinin yoğunluk değeri (slider için).
  double get activeIntensity {
    switch (selectedCategory) {
      case MakeupCategory.foundation:
        return foundationIntensity;
      case MakeupCategory.concealer:
        return concealerIntensity;
      case MakeupCategory.contour:
        return contourIntensity;
      case MakeupCategory.eyebrow:
        return eyebrowIntensity;
      case MakeupCategory.eyeshadow:
        return eyeshadowIntensity;
      case MakeupCategory.blush:
        return blushIntensity;
      case MakeupCategory.lipLiner:
        return lipLinerIntensity;
      case MakeupCategory.lip:
        return lipIntensity;
      case MakeupCategory.preset:
        return presetIntensity;
    }
  }

  /// Aktif makyaj katmanının herhangi birinin açık olup olmadığını belirtir.
  bool get hasAnyMakeup =>
      (foundationColor != null && foundationIntensity > 0) ||
      (concealerColor != null && concealerIntensity > 0) ||
      (contourColor != null && contourIntensity > 0) ||
      (eyebrowColor != null && eyebrowIntensity > 0) ||
      (eyeshadowColor != null && eyeshadowIntensity > 0) ||
      (blushColor != null && blushIntensity > 0) ||
      (lipLinerColor != null && lipLinerIntensity > 0) ||
      (lipColor != null && lipIntensity > 0);

  /// Seçili kategorideki yoğunluğu günceller.
  MakeupState withActiveIntensity(double value) {
    final clamped = value.clamp(0.0, 1.0);
    switch (selectedCategory) {
      case MakeupCategory.foundation:
        return copyWith(foundationIntensity: clamped, clearPreset: true);
      case MakeupCategory.concealer:
        return copyWith(concealerIntensity: clamped, clearPreset: true);
      case MakeupCategory.contour:
        return copyWith(contourIntensity: clamped, clearPreset: true);
      case MakeupCategory.eyebrow:
        return copyWith(eyebrowIntensity: clamped, clearPreset: true);
      case MakeupCategory.eyeshadow:
        return copyWith(eyeshadowIntensity: clamped, clearPreset: true);
      case MakeupCategory.blush:
        return copyWith(blushIntensity: clamped, clearPreset: true);
      case MakeupCategory.lipLiner:
        return copyWith(lipLinerIntensity: clamped, clearPreset: true);
      case MakeupCategory.lip:
        return copyWith(lipIntensity: clamped, clearPreset: true);
      case MakeupCategory.preset:
        return copyWith(
          presetIntensity: clamped,
          lipIntensity: (lipIntensity == 0 ? 0.6 : lipIntensity),
        );
    }
  }

  /// Belirli bir kategoriye renk atar veya temizler.
  MakeupState withCategoryColor(MakeupCategory category, Color? color) {
    switch (category) {
      case MakeupCategory.foundation:
        return copyWith(
          foundationColor: color,
          clearFoundationColor: color == null,
          clearPreset: true,
          showOriginal: false,
        );
      case MakeupCategory.concealer:
        return copyWith(
          concealerColor: color,
          clearConcealerColor: color == null,
          clearPreset: true,
          showOriginal: false,
        );
      case MakeupCategory.contour:
        return copyWith(
          contourColor: color,
          clearContourColor: color == null,
          clearPreset: true,
          showOriginal: false,
        );
      case MakeupCategory.eyebrow:
        return copyWith(
          eyebrowColor: color,
          clearEyebrowColor: color == null,
          clearPreset: true,
          showOriginal: false,
        );
      case MakeupCategory.eyeshadow:
        return copyWith(
          eyeshadowColor: color,
          clearEyeshadowColor: color == null,
          clearPreset: true,
          showOriginal: false,
        );
      case MakeupCategory.blush:
        return copyWith(
          blushColor: color,
          clearBlushColor: color == null,
          clearPreset: true,
          showOriginal: false,
        );
      case MakeupCategory.lipLiner:
        return copyWith(
          lipLinerColor: color,
          clearLipLinerColor: color == null,
          clearPreset: true,
          showOriginal: false,
        );
      case MakeupCategory.lip:
        return copyWith(
          lipColor: color,
          clearLipColor: color == null,
          clearPreset: true,
          showOriginal: false,
        );
      case MakeupCategory.preset:
        return this;
    }
  }

  /// Hazır stil uygular.
  MakeupState applyPreset(MakeupPreset preset) {
    return copyWith(
      selectedCategory: MakeupCategory.preset,
      selectedPresetId: preset.id,
      foundationColor: preset.foundationColor,
      clearFoundationColor: preset.foundationColor == null,
      foundationIntensity: preset.foundationIntensity,
      concealerColor: preset.concealerColor,
      clearConcealerColor: preset.concealerColor == null,
      concealerIntensity: preset.concealerIntensity,
      contourColor: preset.contourColor,
      clearContourColor: preset.contourColor == null,
      contourIntensity: preset.contourIntensity,
      eyebrowColor: preset.eyebrowColor,
      clearEyebrowColor: preset.eyebrowColor == null,
      eyebrowIntensity: preset.eyebrowIntensity,
      lipLinerColor: preset.lipLinerColor,
      clearLipLinerColor: preset.lipLinerColor == null,
      lipLinerIntensity: preset.lipLinerIntensity,
      lipColor: preset.lipColor,
      lipIntensity: preset.lipIntensity,
      blushColor: preset.blushColor,
      blushIntensity: preset.blushIntensity,
      eyeshadowColor: preset.eyeshadowColor,
      eyeshadowIntensity: preset.eyeshadowIntensity,
      presetIntensity: 1.0,
      showOriginal: false,
    );
  }

  /// Tüm makyaj katmanlarını temizler.
  MakeupState clearAllMakeup() {
    return copyWith(
      clearFoundationColor: true,
      clearConcealerColor: true,
      clearContourColor: true,
      clearEyebrowColor: true,
      clearEyeshadowColor: true,
      clearBlushColor: true,
      clearLipLinerColor: true,
      clearLipColor: true,
      clearPreset: true,
    );
  }

  double _effective(double raw) => selectedPresetId != null
      ? (raw * presetIntensity).clamp(0.0, 1.0)
      : raw.clamp(0.0, 1.0);

  double get effectiveFoundationIntensity => _effective(foundationIntensity);
  double get effectiveConcealerIntensity => _effective(concealerIntensity);
  double get effectiveContourIntensity => _effective(contourIntensity);
  double get effectiveEyebrowIntensity => _effective(eyebrowIntensity);
  double get effectiveEyeshadowIntensity => _effective(eyeshadowIntensity);
  double get effectiveBlushIntensity => _effective(blushIntensity);
  double get effectiveLipLinerIntensity => _effective(lipLinerIntensity);
  double get effectiveLipIntensity => _effective(lipIntensity);

  MakeupState copyWith({
    MakeupCategory? selectedCategory,
    Color? foundationColor,
    bool clearFoundationColor = false,
    Color? concealerColor,
    bool clearConcealerColor = false,
    Color? contourColor,
    bool clearContourColor = false,
    Color? eyebrowColor,
    bool clearEyebrowColor = false,
    Color? eyeshadowColor,
    bool clearEyeshadowColor = false,
    Color? blushColor,
    bool clearBlushColor = false,
    Color? lipLinerColor,
    bool clearLipLinerColor = false,
    Color? lipColor,
    bool clearLipColor = false,
    double? foundationIntensity,
    double? concealerIntensity,
    double? contourIntensity,
    double? eyebrowIntensity,
    double? eyeshadowIntensity,
    double? blushIntensity,
    double? lipLinerIntensity,
    double? lipIntensity,
    double? presetIntensity,
    String? selectedPresetId,
    bool clearPreset = false,
    bool? showOriginal,
    bool? splitCompareMode,
    double? splitPosition,
    SkinAnalysisStatus? analysisStatus,
    String? skinToneLabel,
    SkinToneResult? skinAnalysis,
    bool clearSkinAnalysis = false,
    bool? faceDetected,
    bool? showFaceGuides,
    bool? showRoiOverlay,
    LightingMode? lightingMode,
    bool? autoLightCalibration,
    MakeupTexture? lipTexture,
    MakeupTexture? eyeshadowTexture,
    MakeupTexture? blushTexture,
    FaceShapeResult? faceShapeResult,
    bool clearFaceShape = false,
    FacialExpressionResult? faceExpression,
    bool clearFaceExpression = false,
    DetectedOutfitResult? detectedOutfit,
    bool clearDetectedOutfit = false,
  }) {
    return MakeupState(
      selectedCategory: selectedCategory ?? this.selectedCategory,
      foundationColor: clearFoundationColor
          ? null
          : (foundationColor ?? this.foundationColor),
      concealerColor:
          clearConcealerColor ? null : (concealerColor ?? this.concealerColor),
      contourColor:
          clearContourColor ? null : (contourColor ?? this.contourColor),
      eyebrowColor:
          clearEyebrowColor ? null : (eyebrowColor ?? this.eyebrowColor),
      eyeshadowColor:
          clearEyeshadowColor ? null : (eyeshadowColor ?? this.eyeshadowColor),
      blushColor: clearBlushColor ? null : (blushColor ?? this.blushColor),
      lipLinerColor:
          clearLipLinerColor ? null : (lipLinerColor ?? this.lipLinerColor),
      lipColor: clearLipColor ? null : (lipColor ?? this.lipColor),
      foundationIntensity: foundationIntensity ?? this.foundationIntensity,
      concealerIntensity: concealerIntensity ?? this.concealerIntensity,
      contourIntensity: contourIntensity ?? this.contourIntensity,
      eyebrowIntensity: eyebrowIntensity ?? this.eyebrowIntensity,
      eyeshadowIntensity: eyeshadowIntensity ?? this.eyeshadowIntensity,
      blushIntensity: blushIntensity ?? this.blushIntensity,
      lipLinerIntensity: lipLinerIntensity ?? this.lipLinerIntensity,
      lipIntensity: lipIntensity ?? this.lipIntensity,
      presetIntensity: presetIntensity ?? this.presetIntensity,
      selectedPresetId:
          clearPreset ? null : (selectedPresetId ?? this.selectedPresetId),
      showOriginal: showOriginal ?? this.showOriginal,
      splitCompareMode: splitCompareMode ?? this.splitCompareMode,
      splitPosition: (splitPosition ?? this.splitPosition).clamp(0.1, 0.9),
      analysisStatus: analysisStatus ?? this.analysisStatus,
      skinToneLabel: skinToneLabel ?? this.skinToneLabel,
      skinAnalysis: clearSkinAnalysis ? null : (skinAnalysis ?? this.skinAnalysis),
      faceDetected: faceDetected ?? this.faceDetected,
      showFaceGuides: showFaceGuides ?? this.showFaceGuides,
      showRoiOverlay: showRoiOverlay ?? this.showRoiOverlay,
      lightingMode: lightingMode ?? this.lightingMode,
      autoLightCalibration: autoLightCalibration ?? this.autoLightCalibration,
      lipTexture: lipTexture ?? this.lipTexture,
      eyeshadowTexture: eyeshadowTexture ?? this.eyeshadowTexture,
      blushTexture: blushTexture ?? this.blushTexture,
      faceShapeResult:
          clearFaceShape ? null : (faceShapeResult ?? this.faceShapeResult),
      faceExpression: clearFaceExpression
          ? null
          : (faceExpression ?? this.faceExpression),
      detectedOutfit: clearDetectedOutfit
          ? null
          : (detectedOutfit ?? this.detectedOutfit),
    );
  }
}
