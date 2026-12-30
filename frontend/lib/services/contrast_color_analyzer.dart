import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/makeup_category.dart';
import '../models/makeup_palette.dart';
import '../models/makeup_state.dart';
import 'color_calibration_service.dart';
import 'skin_tone_analyzer.dart';
import 'store_product_matcher.dart';

/// Ten – Göz – Kaş/Saç açıklık farkına (`ΔL*`) göre kişisel yüz kontrast seviyesi.
enum FacialContrastLevel {
  low,
  medium,
  high;

  String get title {
    switch (this) {
      case FacialContrastLevel.low:
        return 'Düşük Kontrast';
      case FacialContrastLevel.medium:
        return 'Orta Kontrast';
      case FacialContrastLevel.high:
        return 'Yüksek Kontrast';
    }
  }

  String get shortLabel {
    switch (this) {
      case FacialContrastLevel.low:
        return 'Düşük';
      case FacialContrastLevel.medium:
        return 'Orta';
      case FacialContrastLevel.high:
        return 'Yüksek';
    }
  }

  String get intensityRecommendation {
    switch (this) {
      case FacialContrastLevel.low:
        return 'Yumuşak Geçiş · %35–52 Yoğunluk';
      case FacialContrastLevel.medium:
        return 'Dengeli Vurgu · %45–66 Yoğunluk';
      case FacialContrastLevel.high:
        return 'Belirgin Kontrast · %55–82 Yoğunluk';
    }
  }

  String get makeupRule {
    switch (this) {
      case FacialContrastLevel.low:
        return 'Yüzünde tonlar birbirine yakın olduğu için sert çizgiler yerine monokrom, yumuşak geçişli nude/şeftali ve hafif saten dokular seni en doğal gösterir.';
      case FacialContrastLevel.medium:
        return 'Dengeli bir açıklık farkın var: ya dudakta ya gözde tek bir odak noktası seçip diğer bölgeleri yumuşak tutarak zahmetsiz derinlik yakalarsın.';
      case FacialContrastLevel.high:
        return 'Tenin ile göz/kaş rengin arasında güçlü bir açıklık farkı var: net çerçeveli rujlar, belirgin kaşlar ve zıt vurgu tonları yüz hatlarını anında öne çıkarır.';
    }
  }

  double get intensityScale {
    switch (this) {
      case FacialContrastLevel.low:
        return 0.44;
      case FacialContrastLevel.medium:
        return 0.58;
      case FacialContrastLevel.high:
        return 0.74;
    }
  }
}

/// CIE L*C*h° renk çemberinden türetilen ana (180°) veya split-kontrast (±150°) renk.
class ContrastAccentColor {
  final String name;
  final String role;
  final Color color;
  final double hueAngleDeg;
  final String usageTip;

  const ContrastAccentColor({
    required this.name,
    required this.role,
    required this.color,
    required this.hueAngleDeg,
    required this.usageTip,
  });

  String get hexCode => StoreProductMatcher.colorToHex(color);
}

/// Kişisel Kontrast Rengi ve Yüz Kontrast Seviyesi (`ΔL*`) analiz raporu.
class ContrastColorReport {
  final FacialContrastLevel level;
  final double deltaL;
  final int contrastScore; // 0..100
  final bool hasLiveFeatureSample;

  final Color skinColor;
  final Color eyeColor;
  final Color hairBrowColor;

  final double skinHueDeg;
  final ContrastAccentColor primaryContrast;
  final List<ContrastAccentColor> splitContrasts;

  final MakeupColorOption recommendedLip;
  final MakeupColorOption recommendedLipLiner;
  final MakeupColorOption recommendedEyeshadow;
  final MakeupColorOption recommendedBlush;
  final MakeupColorOption recommendedContour;

  final String stylingAdvice;

  const ContrastColorReport({
    required this.level,
    required this.deltaL,
    required this.contrastScore,
    required this.hasLiveFeatureSample,
    required this.skinColor,
    required this.eyeColor,
    required this.hairBrowColor,
    required this.skinHueDeg,
    required this.primaryContrast,
    required this.splitContrasts,
    required this.recommendedLip,
    required this.recommendedLipLiner,
    required this.recommendedEyeshadow,
    required this.recommendedBlush,
    required this.recommendedContour,
    required this.stylingAdvice,
  });

  /// Kontrast seviyesine göre kalibre edilmiş yoğunluklarla tam AR makyaj durumu üretir.
  MakeupState buildRecommendedMakeupState({
    required String skinToneLabel,
    SkinToneResult? skinAnalysis,
  }) {
    final (double lipI, double linerI, double shadowI, double blushI, double contourI) =
        switch (level) {
      FacialContrastLevel.low => (0.50, 0.36, 0.38, 0.38, 0.35),
      FacialContrastLevel.medium => (0.64, 0.50, 0.50, 0.48, 0.45),
      FacialContrastLevel.high => (0.80, 0.66, 0.62, 0.55, 0.55),
    };

    return MakeupState(
      selectedCategory: MakeupCategory.lip,
      lipColor: recommendedLip.color,
      lipIntensity: lipI,
      lipLinerColor: recommendedLipLiner.color,
      lipLinerIntensity: linerI,
      eyeshadowColor: recommendedEyeshadow.color,
      eyeshadowIntensity: shadowI,
      blushColor: recommendedBlush.color,
      blushIntensity: blushI,
      contourColor: recommendedContour.color,
      contourIntensity: contourI,
      skinToneLabel: skinToneLabel,
      skinAnalysis: skinAnalysis,
      analysisStatus: skinAnalysis != null
          ? SkinAnalysisStatus.ready
          : SkinAnalysisStatus.idle,
    );
  }
}

/// **CIE L\*C\*h° Kontrast Rengi & Yüz Kontrastı Analiz Motoru**
///
/// 1) Ten, göz ve kaş/saç parlaklık (`L*`) farkından `ΔL*` hesaplayarak yüzü
///    **Düşük / Orta / Yüksek Kontrast** olarak sınıflandırır.
/// 2) Ten renginin CIE L\*C\*h° ton açısından tam **180° zıt (tamamlayıcı)** ve
///    **±150° split-kontrast** giyilebilir vurgu renklerini üretir.
/// 3) Kullanıcının kontrast seviyesine ve alt tonuna göre gerçek kozmetik
///    katalogdan dengeli makyaj önerisi seçer.
class ContrastColorAnalyzer {
  const ContrastColorAnalyzer._();

  static ContrastColorReport analyze({
    required Color skinColor,
    required LabColor skinLab,
    required String undertone,
    Color? eyeColor,
    Color? hairBrowColor,
  }) {
    final hasLiveFeatureSample = eyeColor != null && hairBrowColor != null;
    final lowerTone = undertone.toLowerCase();

    final resolvedEye = eyeColor ?? _defaultEyeColor(skinLab, lowerTone);
    final resolvedHairBrow =
        hairBrowColor ?? _defaultHairBrowColor(skinLab, lowerTone);

    final eyeLab = ColorCalibrationService.srgbToLab(resolvedEye);
    final hairBrowLab = ColorCalibrationService.srgbToLab(resolvedHairBrow);

    final deltaL = math.max(
      (skinLab.l - hairBrowLab.l).abs(),
      (skinLab.l - eyeLab.l).abs(),
    );

    final FacialContrastLevel level;
    if (deltaL < 24.0) {
      level = FacialContrastLevel.low;
    } else if (deltaL < 42.0) {
      level = FacialContrastLevel.medium;
    } else {
      level = FacialContrastLevel.high;
    }

    final contrastScore = (deltaL / 62.0 * 100.0).round().clamp(18, 98);
    final skinHue = skinLab.hueDegrees;

    // 180° tam zıt kontrast ve ±150° (150° / 210°) split-kontrast açıları
    final primaryHue = _wrapHue(skinHue + 180.0);
    final splitPlusHue = _wrapHue(skinHue + 150.0);
    final splitMinusHue = _wrapHue(skinHue + 210.0);

    final (double targetL, double targetC) = switch (level) {
      FacialContrastLevel.low => (52.0, 34.0),
      FacialContrastLevel.medium => (44.0, 42.0),
      FacialContrastLevel.high => (36.0, 48.0),
    };

    final primaryColor = _lchToColor(targetL, targetC, primaryHue);
    final splitPlusColor = _lchToColor(targetL + 3.0, targetC * 0.94, splitPlusHue);
    final splitMinusColor = _lchToColor(targetL - 2.0, targetC * 0.96, splitMinusHue);

    final primaryAccent = ContrastAccentColor(
      name: _turkishNameForHue(primaryHue, targetL),
      role: 'Ana Zıt Kontrast · 180°',
      color: primaryColor,
      hueAngleDeg: primaryHue,
      usageTip: 'Göz farı vurgusunda, küpe/şal ve üst kıyafette yüzünü en çok canlandıran zıt ton.',
    );

    final splitAccents = <ContrastAccentColor>[
      ContrastAccentColor(
        name: _turkishNameForHue(splitPlusHue, targetL + 3.0),
        role: 'Split-Kontrast · +150°',
        color: splitPlusColor,
        hueAngleDeg: splitPlusHue,
        usageTip: 'Günlük kombin ve yumuşak göz farı geçişleri için dengeli kontrast eşlikçisi.',
      ),
      ContrastAccentColor(
        name: _turkishNameForHue(splitMinusHue, targetL - 2.0),
        role: 'Split-Kontrast · -150°',
        color: splitMinusColor,
        hueAngleDeg: splitMinusHue,
        usageTip: 'Akşam görünümünde ve derinleştirici vurgu tonlarında zengin denge sağlar.',
      ),
    ];

    final (lip, liner, shadow, blush, contour) = _pickCatalogShades(
      level: level,
      undertoneLower: lowerTone,
      primaryAccent: primaryColor,
    );

    final advice =
        'Ten tonun (${skinHue.round()}° L*C*h°) için ana zıt kontrastın '
        '${primaryAccent.name} (${primaryAccent.hexCode}). '
        '${level.title} (ΔL* ${deltaL.toStringAsFixed(1)}) profilinde '
        '${lip.name} ruj ve ${shadow.name} far en dengeli kontrast etkisini verir.';

    return ContrastColorReport(
      level: level,
      deltaL: deltaL,
      contrastScore: contrastScore,
      hasLiveFeatureSample: hasLiveFeatureSample,
      skinColor: skinColor,
      eyeColor: resolvedEye,
      hairBrowColor: resolvedHairBrow,
      skinHueDeg: skinHue,
      primaryContrast: primaryAccent,
      splitContrasts: splitAccents,
      recommendedLip: lip,
      recommendedLipLiner: liner,
      recommendedEyeshadow: shadow,
      recommendedBlush: blush,
      recommendedContour: contour,
      stylingAdvice: advice,
    );
  }

  static double _wrapHue(double deg) {
    final m = deg % 360.0;
    return m < 0 ? m + 360.0 : m;
  }

  static Color _lchToColor(double l, double c, double hueDeg) {
    final rad = hueDeg * math.pi / 180.0;
    return ColorCalibrationService.labToSrgb(
      LabColor(
        l.clamp(22.0, 76.0),
        c * math.cos(rad),
        c * math.sin(rad),
      ),
    );
  }

  static Color _defaultEyeColor(LabColor skinLab, String undertoneLower) {
    if (undertoneLower.contains('soğuk')) {
      return const Color(0xFF4F5D6B); // Küllü ela / gri-mavi
    }
    if (undertoneLower.contains('zeytin')) {
      return const Color(0xFF564B35); // Zeytin ela
    }
    if (skinLab.l >= 72.0) {
      return const Color(0xFF5B6350); // Açık yeşil-ela
    }
    return const Color(0xFF3F2B22); // Sıcak koyu kahve
  }

  static Color _defaultHairBrowColor(LabColor skinLab, String undertoneLower) {
    if (skinLab.l >= 74.0) {
      return undertoneLower.contains('soğuk')
          ? const Color(0xFF493F3C) // Soğuk koyu küllü (yüksek/orta kontrast)
          : const Color(0xFF7B5D45); // Açık kumral
    }
    if (skinLab.l >= 58.0) {
      return undertoneLower.contains('sıcak')
          ? const Color(0xFF4A3124) // Sıcak çikolata
          : const Color(0xFF3B2D28); // Koyu kestane
    }
    return const Color(0xFF231B19); // Derin espresso siyah
  }

  static String _turkishNameForHue(double hue, double l) {
    final isDark = l < 40.0;
    final isLight = l > 54.0;
    if (hue >= 340 || hue < 22) {
      return isDark ? 'Kızıl Bordo' : (isLight ? 'Gül Kırmızı' : 'Kadife Kırmızı');
    }
    if (hue < 50) {
      return isDark ? 'Koyu Kiremit' : 'Sıcak Mercan';
    }
    if (hue < 82) {
      return isDark ? 'Bronz Kehribar' : 'Altın Kehribar';
    }
    if (hue < 120) {
      return isDark ? 'Derin Zeytin' : 'Zeytin Yeşili';
    }
    if (hue < 168) {
      return isDark ? 'Zümrüt Yeşili' : (isLight ? 'Adaçayı Yeşili' : 'Orman Yeşili');
    }
    if (hue < 218) {
      return isDark ? 'Petrol Mavisi' : (isLight ? 'Buzul Mavisi' : 'Okyanus Mavisi');
    }
    if (hue < 268) {
      return isDark ? 'Gece Laciverti' : 'Derin Safir';
    }
    if (hue < 308) {
      return isDark ? 'Mürdüm Eriği' : 'Asil Lavanta';
    }
    return isDark ? 'Vişne Şarabı' : 'Böğürtlen Gül';
  }

  static (
    MakeupColorOption,
    MakeupColorOption,
    MakeupColorOption,
    MakeupColorOption,
    MakeupColorOption,
  ) _pickCatalogShades({
    required FacialContrastLevel level,
    required String undertoneLower,
    required Color primaryAccent,
  }) {
    final isCool = undertoneLower.contains('soğuk');
    final isWarm = undertoneLower.contains('sıcak') ||
        undertoneLower.contains('zeytin');

    final MakeupColorOption lip = switch (level) {
      FacialContrastLevel.low => isCool
          ? MakeupCatalog.lipColors[5] // Pembe Nude
          : MakeupCatalog.lipColors[7], // Şeftali Nude
      FacialContrastLevel.medium => isCool
          ? MakeupCatalog.lipColors[0] // Gül Kurusu
          : MakeupCatalog.lipColors[4], // Tarçın Nude
      FacialContrastLevel.high => isCool
          ? MakeupCatalog.lipColors[3] // Kadife Bordo
          : MakeupCatalog.lipColors[1], // Klasik Kırmızı
    };

    final MakeupColorOption liner = switch (level) {
      FacialContrastLevel.low => isCool
          ? MakeupCatalog.lipLinerColors[1] // Pembe Nude
          : MakeupCatalog.lipLinerColors[0], // Doğal Nude
      FacialContrastLevel.medium => isCool
          ? MakeupCatalog.lipLinerColors[2] // Gül Kurusu
          : MakeupCatalog.lipLinerColors[3], // Tarçın Nude
      FacialContrastLevel.high => isCool
          ? MakeupCatalog.lipLinerColors[9] // Kadife Bordo
          : MakeupCatalog.lipLinerColors[6], // Klasik Kırmızı
    };

    // Ana kontrast rengine en yakın göz farı tonunu CIEDE2000 ile seç
    final accentLab = ColorCalibrationService.srgbToLab(primaryAccent);
    MakeupColorOption bestShadow = MakeupCatalog.eyeshadowColors.first;
    double bestDist = double.infinity;
    for (final candidate in MakeupCatalog.eyeshadowColors) {
      final d = ColorCalibrationService.deltaE2000(
        accentLab,
        ColorCalibrationService.srgbToLab(candidate.color),
      );
      if (d < bestDist) {
        bestDist = d;
        bestShadow = candidate;
      }
    }

    final MakeupColorOption blush = switch (level) {
      FacialContrastLevel.low => isCool
          ? MakeupCatalog.blushColors[8] // Bebek Pembe
          : MakeupCatalog.blushColors[0], // Şeftali
      FacialContrastLevel.medium => isCool
          ? MakeupCatalog.blushColors[1] // Toz Pembe
          : (isWarm
              ? MakeupCatalog.blushColors[3] // Bronz Gül
              : MakeupCatalog.blushColors[2]), // Gül Yaprağı
      FacialContrastLevel.high => isCool
          ? MakeupCatalog.blushColors[5] // Vişne
          : MakeupCatalog.blushColors[6], // Kiremit Bronz
    };

    final MakeupColorOption contour = switch (level) {
      FacialContrastLevel.low => isCool
          ? MakeupCatalog.contourColors[0] // Açık Küllü
          : MakeupCatalog.contourColors[2], // Altın Kum
      FacialContrastLevel.medium => isCool
          ? MakeupCatalog.contourColors[1] // Soğuk Taupe
          : MakeupCatalog.contourColors[3], // Sıcak Bronz
      FacialContrastLevel.high => isCool
          ? MakeupCatalog.contourColors[4] // Karamel Kontür
          : MakeupCatalog.contourColors[6], // Derin Kakao
    };

    return (lip, liner, bestShadow, blush, contour);
  }
}
