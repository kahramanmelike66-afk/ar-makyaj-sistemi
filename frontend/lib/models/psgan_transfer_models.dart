import 'package:material_ui/material_ui.dart';

/// PSGAN (Pose and Expression Robust Spatial-Aware Makeup Transfer) mimarisine
/// göre bir referans fotoğraftan (MDNet) damıtılan bölgesel makyaj stil matrisi.
class PsganMakeupStyle {
  final String id;
  final String name;
  final String subtitle;
  final String sourceLabel;
  final String? imagePath;

  final Color referenceSkinColor;
  final Color? foundationColor;
  final double foundationIntensity;
  final Color? concealerColor;
  final double concealerIntensity;
  final Color? eyebrowColor;
  final double eyebrowIntensity;
  final Color? eyeshadowColor;
  final double eyeshadowIntensity;
  final Color? blushColor;
  final double blushIntensity;
  final Color? lipColor;
  final double lipIntensity;
  final int confidencePercent;

  const PsganMakeupStyle({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.sourceLabel,
    this.imagePath,
    required this.referenceSkinColor,
    this.foundationColor,
    this.foundationIntensity = 0.0,
    this.concealerColor,
    this.concealerIntensity = 0.0,
    this.eyebrowColor,
    this.eyebrowIntensity = 0.0,
    this.eyeshadowColor,
    this.eyeshadowIntensity = 0.0,
    this.blushColor,
    this.blushIntensity = 0.0,
    this.lipColor,
    this.lipIntensity = 0.0,
    this.confidencePercent = 94,
  });
}

/// PSGAN özelleştirilebilir transfer ayarları:
/// - Global transfer şiddeti (α)
/// - Kısmi / Bölgesel transfer (Partial Transfer: dudak, göz, allık, ten, kaş)
/// - İki referans stil karışımı (Interpolated Transfer: λ)
class PsganTransferConfig {
  final double transferStrength;
  final bool transferLips;
  final bool transferEyes;
  final bool transferBlush;
  final bool transferSkin;
  final bool transferBrows;
  final PsganMakeupStyle? secondaryStyle;
  final double interpolationWeight; // 0.0 = %100 A, 1.0 = %100 B

  const PsganTransferConfig({
    this.transferStrength = 0.88,
    this.transferLips = true,
    this.transferEyes = true,
    this.transferBlush = true,
    this.transferSkin = true,
    this.transferBrows = true,
    this.secondaryStyle,
    this.interpolationWeight = 0.0,
  });

  PsganTransferConfig copyWith({
    double? transferStrength,
    bool? transferLips,
    bool? transferEyes,
    bool? transferBlush,
    bool? transferSkin,
    bool? transferBrows,
    PsganMakeupStyle? secondaryStyle,
    bool clearSecondaryStyle = false,
    double? interpolationWeight,
  }) {
    return PsganTransferConfig(
      transferStrength:
          (transferStrength ?? this.transferStrength).clamp(0.0, 1.0),
      transferLips: transferLips ?? this.transferLips,
      transferEyes: transferEyes ?? this.transferEyes,
      transferBlush: transferBlush ?? this.transferBlush,
      transferSkin: transferSkin ?? this.transferSkin,
      transferBrows: transferBrows ?? this.transferBrows,
      secondaryStyle: clearSecondaryStyle
          ? null
          : (secondaryStyle ?? this.secondaryStyle),
      interpolationWeight:
          (interpolationWeight ?? this.interpolationWeight).clamp(0.0, 1.0),
    );
  }
}

/// Referans fotoğraf seçmeden de hemen denenebilecek 6 editoryal PSGAN referans stili.
class PsganReferenceCatalog {
  const PsganReferenceCatalog._();

  static const List<PsganMakeupStyle> studioReferences = [
    PsganMakeupStyle(
      id: 'psgan_red_carpet',
      name: 'Kırmızı Halı',
      subtitle: 'Klasik kırmızı dudak, dumanlı taupe göz ve sıcak bronz yanak',
      sourceLabel: 'Stüdyo Referans · MDNet',
      referenceSkinColor: Color(0xFFDAB496),
      foundationColor: Color(0xFFDAB496),
      foundationIntensity: 0.44,
      concealerColor: Color(0xFFF5E3D3),
      concealerIntensity: 0.48,
      eyebrowColor: Color(0xFF422F26),
      eyebrowIntensity: 0.52,
      eyeshadowColor: Color(0xFF7E6F6B),
      eyeshadowIntensity: 0.58,
      blushColor: Color(0xFFC17260),
      blushIntensity: 0.45,
      lipColor: Color(0xFFA81D2C),
      lipIntensity: 0.82,
      confidencePercent: 97,
    ),
    PsganMakeupStyle(
      id: 'psgan_korean_glow',
      name: 'Kore Glass Glow',
      subtitle: 'Aydınlık porselen ten, bebek pembe yanak ve sulu ahududu dudak',
      sourceLabel: 'Stüdyo Referans · MDNet',
      referenceSkinColor: Color(0xFFF0D5C2),
      foundationColor: Color(0xFFEED3BE),
      foundationIntensity: 0.34,
      concealerColor: Color(0xFFFAF0E6),
      concealerIntensity: 0.50,
      eyebrowColor: Color(0xFF6F5643),
      eyebrowIntensity: 0.36,
      eyeshadowColor: Color(0xFFB97C80),
      eyeshadowIntensity: 0.42,
      blushColor: Color(0xFFE69AB2),
      blushIntensity: 0.52,
      lipColor: Color(0xFFB0345D),
      lipIntensity: 0.68,
      confidencePercent: 96,
    ),
    PsganMakeupStyle(
      id: 'psgan_sunset_bronze',
      name: 'Altın Günbatımı',
      subtitle: 'Bakır-altın far, güneş bronz allık ve karamel-tarçın dudak',
      sourceLabel: 'Stüdyo Referans · MDNet',
      referenceSkinColor: Color(0xFFCEA381),
      foundationColor: Color(0xFFCEA381),
      foundationIntensity: 0.40,
      concealerColor: Color(0xFFE4C0A2),
      concealerIntensity: 0.44,
      eyebrowColor: Color(0xFF5D3F2E),
      eyebrowIntensity: 0.48,
      eyeshadowColor: Color(0xFFA95E3C),
      eyeshadowIntensity: 0.62,
      blushColor: Color(0xFFC27955),
      blushIntensity: 0.52,
      lipColor: Color(0xFFB1745A),
      lipIntensity: 0.72,
      confidencePercent: 96,
    ),
    PsganMakeupStyle(
      id: 'psgan_berry_night',
      name: 'Böğürtlen Gece',
      subtitle: 'Mürdüm-bordo göz makyajı, vişne allık ve derin şarap dudaklar',
      sourceLabel: 'Stüdyo Referans · MDNet',
      referenceSkinColor: Color(0xFFE5C4A8),
      foundationColor: Color(0xFFE5C4A8),
      foundationIntensity: 0.45,
      concealerColor: Color(0xFFF5E3D3),
      concealerIntensity: 0.50,
      eyebrowColor: Color(0xFF2E221D),
      eyebrowIntensity: 0.55,
      eyeshadowColor: Color(0xFF6B2D3E),
      eyeshadowIntensity: 0.64,
      blushColor: Color(0xFF9B4F6B),
      blushIntensity: 0.48,
      lipColor: Color(0xFF541828),
      lipIntensity: 0.84,
      confidencePercent: 95,
    ),
    PsganMakeupStyle(
      id: 'psgan_clean_girl',
      name: 'Clean Girl',
      subtitle: 'Doğal hafif ten, şampanya göz kapağı ve pembe nude dudaklar',
      sourceLabel: 'Stüdyo Referans · MDNet',
      referenceSkinColor: Color(0xFFE5C4A8),
      foundationColor: Color(0xFFE5C4A8),
      foundationIntensity: 0.26,
      concealerColor: Color(0xFFF0D4BD),
      concealerIntensity: 0.36,
      eyebrowColor: Color(0xFF6F5643),
      eyebrowIntensity: 0.42,
      eyeshadowColor: Color(0xFFCDA98E),
      eyeshadowIntensity: 0.34,
      blushColor: Color(0xFFDF8599),
      blushIntensity: 0.38,
      lipColor: Color(0xFFC37E86),
      lipIntensity: 0.56,
      confidencePercent: 97,
    ),
    PsganMakeupStyle(
      id: 'psgan_emerald_gala',
      name: 'Zümrüt Gala',
      subtitle: 'Zümrüt saten gözler, kiremit bronz allık ve şeftali nude dudak',
      sourceLabel: 'Stüdyo Referans · MDNet',
      referenceSkinColor: Color(0xFFC8A687),
      foundationColor: Color(0xFFC8A687),
      foundationIntensity: 0.42,
      concealerColor: Color(0xFFCBA684),
      concealerIntensity: 0.44,
      eyebrowColor: Color(0xFF422F26),
      eyebrowIntensity: 0.52,
      eyeshadowColor: Color(0xFF2E584B),
      eyeshadowIntensity: 0.66,
      blushColor: Color(0xFFB0634E),
      blushIntensity: 0.46,
      lipColor: Color(0xFFC27C6A),
      lipIntensity: 0.68,
      confidencePercent: 95,
    ),
  ];
}
