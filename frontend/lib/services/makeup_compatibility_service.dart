import 'package:material_ui/material_ui.dart';
import '../models/makeup_category.dart';
import '../models/makeup_palette.dart';
import '../models/makeup_state.dart';
import '../models/style_context.dart';
import 'color_calibration_service.dart';
import 'skin_tone_analyzer.dart';
import 'skin_tone_recommender.dart';

/// Tek bir kozmetik tonunun canlı cilt alt tonu, kombin ve lokasyona göre
/// hesaplanan uyum sonucu.
class ShadeCompatibilityResult {
  final int score; // 0 - 100
  final int skinScore;
  final int outfitScore;
  final int locationScore;
  final String badgeText;
  final String explanation;

  const ShadeCompatibilityResult({
    required this.score,
    required this.skinScore,
    required this.outfitScore,
    required this.locationScore,
    required this.badgeText,
    required this.explanation,
  });
}

/// Kombin rengi + lokasyon ambiyansı + cilt alt tonuna göre üretilen
/// eksiksiz makyaj planı.
class ContextMakeupPlan {
  final OutfitColorOption outfit;
  final LocationAmbience location;
  final int overallScore;
  final int skinHarmonyScore;
  final int outfitHarmonyScore;
  final int locationHarmonyScore;
  final String stylistNote;
  final MakeupColorOption foundation;
  final MakeupColorOption concealer;
  final MakeupColorOption eyebrow;
  final MakeupColorOption eyeshadow;
  final MakeupColorOption blush;
  final MakeupColorOption lip;
  final MakeupState recommendedState;

  const ContextMakeupPlan({
    required this.outfit,
    required this.location,
    required this.overallScore,
    required this.skinHarmonyScore,
    required this.outfitHarmonyScore,
    required this.locationHarmonyScore,
    required this.stylistNote,
    required this.foundation,
    required this.concealer,
    required this.eyebrow,
    required this.eyeshadow,
    required this.blush,
    required this.lip,
    required this.recommendedState,
  });
}

/// CIE L*a*b* / L*C*h° renk harmonisiyle:
/// 1) Seçilen tekil ürünün kullanıcının cilt alt tonu + (varsa) kombini ve
///    lokasyonuyla uyum yüzdesini hesaplar.
/// 2) Seçilen kombin rengi ve gidilecek lokasyon ambiyansına özel en uyumlu
///    tam makyaj planını oluşturur.
class MakeupCompatibilityService {
  const MakeupCompatibilityService._();

  /// Verilen kategorideki renk kodundan katalog nesnesini bulur.
  static MakeupColorOption? findOptionForColor(
    MakeupCategory category,
    Color? color,
  ) {
    if (color == null) return null;
    final list = paletteForCategory(category);
    final argb = color.toARGB32();
    for (final item in list) {
      if (item.color.toARGB32() == argb) return item;
    }
    return null;
  }

  static List<MakeupColorOption> paletteForCategory(MakeupCategory category) {
    switch (category) {
      case MakeupCategory.foundation:
        return MakeupCatalog.foundationColors;
      case MakeupCategory.concealer:
        return MakeupCatalog.concealerColors;
      case MakeupCategory.contour:
        return MakeupCatalog.contourColors;
      case MakeupCategory.eyebrow:
        return MakeupCatalog.eyebrowColors;
      case MakeupCategory.eyeshadow:
        return MakeupCatalog.eyeshadowColors;
      case MakeupCategory.blush:
        return MakeupCatalog.blushColors;
      case MakeupCategory.lipLiner:
        return MakeupCatalog.lipLinerColors;
      case MakeupCategory.lip:
        return MakeupCatalog.lipColors;
      case MakeupCategory.preset:
        return const [];
    }
  }

  /// Seçili kozmetik tonu için CIE L*a*b* tabanlı uyum yüzdesi hesaplar.
  static ShadeCompatibilityResult evaluateShade({
    required MakeupCategory category,
    required MakeupColorOption option,
    required String skinToneLabel,
    SkinToneResult? skinAnalysis,
    OutfitColorOption? outfit,
    LocationAmbience? location,
  }) {
    final skin = skinAnalysis ?? SkinToneAnalyzer.sampleForLabel(skinToneLabel);
    final skinScore = _computeSkinScore(
      category: category,
      option: option,
      skin: skin,
    );

    final outfitScore = outfit != null
        ? _computeOutfitScore(
            category: category,
            option: option,
            outfit: outfit,
          )
        : skinScore;

    final locationScore = location != null
        ? _computeLocationScore(option: option, location: location)
        : skinScore;

    final int total;
    if (outfit != null && location != null) {
      total = (skinScore * 0.50 + outfitScore * 0.28 + locationScore * 0.22)
          .round()
          .clamp(45, 99);
    } else if (outfit != null) {
      total = (skinScore * 0.65 + outfitScore * 0.35).round().clamp(45, 99);
    } else if (location != null) {
      total = (skinScore * 0.70 + locationScore * 0.30).round().clamp(45, 99);
    } else {
      total = skinScore.clamp(45, 99);
    }

    final String badge;
    if (total >= 88) {
      badge = 'Mükemmel Uyum';
    } else if (total >= 76) {
      badge = 'Çok Uyumlu';
    } else if (total >= 65) {
      badge = 'Dengeli';
    } else {
      badge = 'Kontrastlı Seçim';
    }

    final noteParts = <String>[
      '${skin.undertone} ile %$skinScore uyumlu',
      if (outfit != null) '${outfit.name} kombin ile %$outfitScore',
      if (location != null) '${location.name} için %$locationScore',
    ];

    return ShadeCompatibilityResult(
      score: total,
      skinScore: skinScore,
      outfitScore: outfitScore,
      locationScore: locationScore,
      badgeText: badge,
      explanation: noteParts.join(' · '),
    );
  }

  /// Cilt alt tonu + kombin rengi + gidilecek lokasyon ambiyansına özel
  /// tam makyaj kombinasyonu önerir.
  static ContextMakeupPlan recommendForContext({
    required String skinToneLabel,
    SkinToneResult? skinAnalysis,
    required OutfitColorOption outfit,
    required LocationAmbience location,
  }) {
    final skin = skinAnalysis ?? SkinToneAnalyzer.sampleForLabel(skinToneLabel);
    final baseRec = SkinToneRecommender.recommendForLabel(skin.displayLabel);

    // 1) Ten ürünleri (Fondöten, Kapatıcı, Kaş) doğrudan cilt analizinden gelir
    final foundation = _bestFoundationForSkin(skin);
    final concealer = _bestConcealerForSkin(skin);
    final eyebrow = _bestEyebrowForSkin(skin);

    // 2) Ruj, Allık ve Göz Farı: cilt + kombin + lokasyon skorunu maksimize et
    final bestLip = _pickBestOption(
      category: MakeupCategory.lip,
      options: MakeupCatalog.lipColors,
      skin: skin,
      outfit: outfit,
      location: location,
    );
    final bestBlush = _pickBestOption(
      category: MakeupCategory.blush,
      options: MakeupCatalog.blushColors,
      skin: skin,
      outfit: outfit,
      location: location,
    );
    final bestEyeshadow = _pickBestOption(
      category: MakeupCategory.eyeshadow,
      options: MakeupCatalog.eyeshadowColors,
      skin: skin,
      outfit: outfit,
      location: location,
    );

    final lipEval = evaluateShade(
      category: MakeupCategory.lip,
      option: bestLip,
      skinToneLabel: skin.displayLabel,
      skinAnalysis: skin,
      outfit: outfit,
      location: location,
    );
    final eyeEval = evaluateShade(
      category: MakeupCategory.eyeshadow,
      option: bestEyeshadow,
      skinToneLabel: skin.displayLabel,
      skinAnalysis: skin,
      outfit: outfit,
      location: location,
    );

    final skinHarmony = ((lipEval.skinScore + eyeEval.skinScore) / 2).round();
    final outfitHarmony =
        ((lipEval.outfitScore + eyeEval.outfitScore) / 2).round();
    final locationHarmony =
        ((lipEval.locationScore + eyeEval.locationScore) / 2).round();
    final overall =
        (skinHarmony * 0.45 + outfitHarmony * 0.30 + locationHarmony * 0.25)
            .round()
            .clamp(70, 99);

    final factor = location.intensityFactor;
    final state = MakeupState(
      selectedCategory: MakeupCategory.lip,
      foundationColor: foundation.color,
      foundationIntensity: (0.38 * factor).clamp(0.25, 0.58),
      concealerColor: concealer.color,
      concealerIntensity: (0.42 * factor).clamp(0.28, 0.60),
      eyebrowColor: eyebrow.color,
      eyebrowIntensity: (0.45 * factor).clamp(0.32, 0.62),
      eyeshadowColor: bestEyeshadow.color,
      eyeshadowIntensity: (0.48 * factor).clamp(0.30, 0.72),
      blushColor: bestBlush.color,
      blushIntensity: (0.44 * factor).clamp(0.28, 0.62),
      lipColor: bestLip.color,
      lipIntensity: (0.62 * factor).clamp(0.40, 0.85),
      skinToneLabel: skin.displayLabel,
      skinAnalysis: skin,
      analysisStatus: SkinAnalysisStatus.ready,
    );

    final stylistNote =
        '${location.name} ambiyansında ${outfit.name} kombin ve ${skin.undertone} için '
        '${bestLip.name} ruj, ${bestEyeshadow.name} far ve ${bestBlush.name} allık '
        'dengeli kontrast oluşturur. (${baseRec.recommendedPreset.name} çizgisinde)';

    return ContextMakeupPlan(
      outfit: outfit,
      location: location,
      overallScore: overall,
      skinHarmonyScore: skinHarmony,
      outfitHarmonyScore: outfitHarmony,
      locationHarmonyScore: locationHarmony,
      stylistNote: stylistNote,
      foundation: foundation,
      concealer: concealer,
      eyebrow: eyebrow,
      eyeshadow: bestEyeshadow,
      blush: bestBlush,
      lip: bestLip,
      recommendedState: state,
    );
  }

  static MakeupColorOption _pickBestOption({
    required MakeupCategory category,
    required List<MakeupColorOption> options,
    required SkinToneResult skin,
    required OutfitColorOption outfit,
    required LocationAmbience location,
  }) {
    MakeupColorOption best = options.first;
    int bestScore = -1;
    for (final opt in options) {
      final res = evaluateShade(
        category: category,
        option: opt,
        skinToneLabel: skin.displayLabel,
        skinAnalysis: skin,
        outfit: outfit,
        location: location,
      );
      if (res.score > bestScore) {
        bestScore = res.score;
        best = opt;
      }
    }
    return best;
  }

  static int _computeSkinScore({
    required MakeupCategory category,
    required MakeupColorOption option,
    required SkinToneResult skin,
  }) {
    final optLab = ColorCalibrationService.srgbToLab(option.color);
    final skinLab = skin.labColor;

    // Fondöten ve kapatıcıda insan gözünün gerçek renk farkı standardı CIEDE2000 (ΔE00) kullanılır!
    if (category == MakeupCategory.foundation) {
      final deltaE00 = ColorCalibrationService.deltaE2000(optLab, skinLab);
      return (100 - deltaE00 * 2.4).round().clamp(45, 99);
    }

    if (category == MakeupCategory.concealer) {
      // Kapatıcı tenden 4-10 L* birim daha aydınlık olduğunda idealdir
      final targetLab = LabColor(
        (skinLab.l + 7.0).clamp(30.0, 94.0),
        skinLab.a,
        skinLab.b,
      );
      final deltaE00 = ColorCalibrationService.deltaE2000(optLab, targetLab);
      return (99 - deltaE00 * 2.2).round().clamp(48, 99);
    }

    // Renkli kozmetikler (Ruj, Allık, Göz Farı, Kaş): alt ton + kontrast harmonisi
    final undertone = skin.undertone.toLowerCase();
    final sub = option.subtitle.toLowerCase();
    final isCoolPigment = optLab.b < 9.0 || sub.contains('soğuk');
    final isWarmPigment = optLab.b >= 14.0 || sub.contains('sıcak');

    int score = 78;
    if (undertone.contains('soğuk')) {
      if (isCoolPigment) score += 16;
      if (isWarmPigment) score -= 12;
    } else if (undertone.contains('sıcak')) {
      if (isWarmPigment) score += 16;
      if (isCoolPigment && optLab.b < 3.0) score -= 12;
    } else if (undertone.contains('zeytin')) {
      // Zeytin alt tonda sıcak/nötr toprak ve mürdüm tonları çok uyumludur
      if (optLab.b >= 8.0 || option.name.contains('Zeytin') || option.name.contains('Tarçın')) {
        score += 15;
      } else {
        score -= 6;
      }
    } else {
      // Nötr alt ton hemen her tonla dengeli uyum yakalar
      score += 12;
    }

    // Derin ciltlerde çok açık/pastel ürünlerin küllü durmasını cezalandır
    if (skinLab.l < 48 && optLab.l > 68 && category != MakeupCategory.eyeshadow) {
      score -= 14;
    }
    return score.clamp(50, 98);
  }

  static int _computeOutfitScore({
    required MakeupCategory category,
    required MakeupColorOption option,
    required OutfitColorOption outfit,
  }) {
    if (outfit.isNeutral) {
      // Siyah, Beyaz ve Bej kombinler her makyaj rengine yüksek uyum sağlar;
      // kırmızı/bordo ve sıcak bronz özellikle şık durur.
      if (outfit.id == 'out_black' &&
          (option.name.contains('Kırmızı') ||
              option.name.contains('Bordo') ||
              option.name.contains('Dumanlı'))) {
        return 96;
      }
      return 90;
    }

    final optLab = ColorCalibrationService.srgbToLab(option.color);
    final outLab = ColorCalibrationService.srgbToLab(outfit.color);

    // CIE L*C*h° renk çemberi açı farkı
    double hueDiff = (optLab.hueDegrees - outLab.hueDegrees).abs();
    if (hueDiff > 180) hueDiff = 360 - hueDiff;

    // Kırmızı/Bordo kıyafette: birebir uyumlu kırmızı/nude mükemmel, çakışan pembe/mor düşük
    if (outfit.id == 'out_red') {
      if (option.name.contains('Nude') ||
          option.name.contains('Kırmızı') ||
          option.name.contains('Şampanya') ||
          option.name.contains('Bronz')) {
        return 95;
      }
      if (option.name.contains('Mürdüm') || option.name.contains('Böğürtlen')) {
        return 66;
      }
    }

    // Zümrüt/Haki kıyafette: sıcak bronz, kiremit, şeftali, tarçın, zeytin mükemmel
    if (outfit.id == 'out_emerald') {
      if (option.name.contains('Bronz') ||
          option.name.contains('Kiremit') ||
          option.name.contains('Tarçın') ||
          option.name.contains('Zeytin') ||
          option.name.contains('Şeftali') ||
          option.name.contains('Zümrüt')) {
        return 96;
      }
    }

    // Fuşya/Pembe kıyafette: gül kurusu, ahududu, bebek pembe, leylak gül uyumu
    if (outfit.id == 'out_pink') {
      if (option.name.contains('Pembe') ||
          option.name.contains('Gül') ||
          option.name.contains('Ahududu') ||
          option.name.contains('Leylak') ||
          option.name.contains('Şampanya')) {
        return 95;
      }
      if (option.name.contains('Mercan') || option.name.contains('Kiremit')) {
        return 68;
      }
    }

    // Mavi/Kot kıyafette: şeftali, mercan, tarçın, kiraz kırmızı ve lacivert/bronz far harikadır
    if (outfit.id == 'out_sky') {
      if (option.name.contains('Şeftali') ||
          option.name.contains('Mercan') ||
          option.name.contains('Kiraz') ||
          option.name.contains('Bronz') ||
          option.name.contains('Lacivert') ||
          option.name.contains('Nude')) {
        return 95;
      }
    }

    // Turuncu/Mercan ve Sarı/Hardal kıyafette: sıcak bronz, altın bal, kiremit, karamel
    if (outfit.id == 'out_orange' || outfit.id == 'out_yellow') {
      if (option.name.contains('Bronz') ||
          option.name.contains('Altın') ||
          option.name.contains('Kiremit') ||
          option.name.contains('Karamel') ||
          option.name.contains('Şeftali') ||
          option.name.contains('Mocha')) {
        return 96;
      }
      if (option.name.contains('Lavanta') || option.name.contains('Leylak')) {
        return 66;
      }
    }

    // Analog uyum (<= 38°), nötr ton (düşük kroma <= 18) veya tamamlayıcı kontrast (135..180°)
    if (optLab.chroma <= 18.0) return 90;
    if (hueDiff <= 38.0) return 92;
    if (hueDiff >= 130.0) return 86;
    return 74;
  }

  static int _computeLocationScore({
    required MakeupColorOption option,
    required LocationAmbience location,
  }) {
    final optLab = ColorCalibrationService.srgbToLab(option.color);
    int score = 78;

    if (location.preferredFinishes.contains(option.finish)) {
      score += 12;
    }

    if (location.isDramaticEvening) {
      // Gece davetinde derin/belirgin veya ışıltılı tonlar ekstra puan alır
      if (optLab.l < 48 || option.finish == MakeupFinish.luminous) {
        score += 8;
      }
    } else if (location.isWarmDimLight) {
      // Sıcak restoran ışığında orta-derin saten tonlar solmaz
      if (optLab.l >= 28 && optLab.l <= 68) score += 6;
    } else {
      // Gündüz / Ofis / Açık havada çok koyu gotik tonlar yerine doğal/orta tonlar
      if (optLab.l < 26) {
        score -= 10;
      } else {
        score += 6;
      }
    }

    return score.clamp(55, 98);
  }

  static MakeupColorOption _bestFoundationForSkin(SkinToneResult skin) {
    return _pickBestBySkin(MakeupCategory.foundation, MakeupCatalog.foundationColors, skin);
  }

  static MakeupColorOption _bestConcealerForSkin(SkinToneResult skin) {
    return _pickBestBySkin(MakeupCategory.concealer, MakeupCatalog.concealerColors, skin);
  }

  static MakeupColorOption _bestEyebrowForSkin(SkinToneResult skin) {
    if (skin.averageLuminance >= 185) return MakeupCatalog.eyebrowColors[1];
    if (skin.averageLuminance >= 145) return MakeupCatalog.eyebrowColors[2];
    return MakeupCatalog.eyebrowColors[3];
  }

  static MakeupColorOption _pickBestBySkin(
    MakeupCategory category,
    List<MakeupColorOption> list,
    SkinToneResult skin,
  ) {
    var best = list.first;
    var bestScore = -1;
    for (final item in list) {
      final s = _computeSkinScore(category: category, option: item, skin: skin);
      if (s > bestScore) {
        bestScore = s;
        best = item;
      }
    }
    return best;
  }
}
