import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../services/color_calibration_service.dart';
import 'makeup_palette.dart';

/// 4 Temel Mevsimsel Renk Analizi (Seasonal Color Analysis) sınıfı.
enum ColorSeason {
  spring,
  summer,
  autumn,
  winter;

  String get turkishName {
    switch (this) {
      case ColorSeason.spring:
        return 'İlkbahar';
      case ColorSeason.summer:
        return 'Yaz';
      case ColorSeason.autumn:
        return 'Sonbahar';
      case ColorSeason.winter:
        return 'Kış';
    }
  }

  String get englishName {
    switch (this) {
      case ColorSeason.spring:
        return 'Spring';
      case ColorSeason.summer:
        return 'Summer';
      case ColorSeason.autumn:
        return 'Autumn';
      case ColorSeason.winter:
        return 'Winter';
    }
  }

  IconData get icon {
    switch (this) {
      case ColorSeason.spring:
        return Icons.local_florist_outlined;
      case ColorSeason.summer:
        return Icons.wb_sunny_outlined;
      case ColorSeason.autumn:
        return Icons.eco_outlined;
      case ColorSeason.winter:
        return Icons.ac_unit_rounded;
    }
  }
}

/// Tek bir mevsimsel palet rengi.
class SeasonalSwatch {
  final String name;
  final Color color;

  const SeasonalSwatch(this.name, this.color);
}

/// 4 Mevsim Renk Tipi profili (`Warm Spring`, `Cool Summer`, `Warm Autumn`,
/// `Cool Winter` ve alt tipleri) ile kişiye özel en doğru renk paleti.
class SeasonalColorProfile {
  final ColorSeason season;
  final String internationalName;
  final String turkishName;
  final String undertoneTag;
  final String description;
  final String metalHarmony;
  final List<SeasonalSwatch> bestPalette;
  final List<SeasonalSwatch> avoidPalette;
  final MakeupPreset matchingPreset;

  const SeasonalColorProfile({
    required this.season,
    required this.internationalName,
    required this.turkishName,
    required this.undertoneTag,
    required this.description,
    required this.metalHarmony,
    required this.bestPalette,
    required this.avoidPalette,
    required this.matchingPreset,
  });

  String get displayTitle => '$internationalName · $turkishName';
}

/// CIE L*a*b* (`L*`, `a*`, `b*`) ve cilt alt tonu verilerinden 4 Mevsim
/// Renk Tipi (`Warm Spring`, `Cool Summer`, `Warm Autumn`, `Cool Winter`)
/// ve o mevsime özel renk paletini hesaplayan analiz motoru.
class SeasonalColorAnalyzer {
  const SeasonalColorAnalyzer._();

  static final SeasonalColorProfile warmSpring = SeasonalColorProfile(
    season: ColorSeason.spring,
    internationalName: 'Warm Spring',
    turkishName: 'Sıcak İlkbahar',
    undertoneTag: 'Sıcak & Aydınlık Alt Ton',
    description:
        'Aydınlık altın alt tonunuz taze şeftali, canlı mercan, kayısı ve sıcak şampanya tonlarıyla parlar.',
    metalHarmony: 'Sarı Altın & Rose Gold',
    bestPalette: const [
      SeasonalSwatch('Şeftali', Color(0xFFE08B74)),
      SeasonalSwatch('Mercan', Color(0xFFD25A4D)),
      SeasonalSwatch('Kayısı', Color(0xFFE79A77)),
      SeasonalSwatch('Şampanya', Color(0xFFCDA98E)),
      SeasonalSwatch('Altın Bal', Color(0xFFC49456)),
      SeasonalSwatch('Karamel Nude', Color(0xFFB1745A)),
    ],
    avoidPalette: const [
      SeasonalSwatch('Buzlu Gri', Color(0xFF8C92A4)),
      SeasonalSwatch('Soğuk Mor', Color(0xFF6B415E)),
      SeasonalSwatch('Sert Siyah', Color(0xFF1A191D)),
    ],
    matchingPreset: MakeupCatalog.presets[0],
  );

  static final SeasonalColorProfile coolSummer = SeasonalColorProfile(
    season: ColorSeason.summer,
    internationalName: 'Cool Summer',
    turkishName: 'Soğuk Yaz',
    undertoneTag: 'Soğuk & Yumuşak Alt Ton',
    description:
        'Pembe-mavi soğuk alt tonunuz gül kurusu, toz pembe, leylak, lavanta ve yumuşak ahududu tonlarıyla kusursuz uyum yakalar.',
    metalHarmony: 'Gümüş & Beyaz Altın',
    bestPalette: const [
      SeasonalSwatch('Gül Kurusu', Color(0xFFAF5762)),
      SeasonalSwatch('Toz Pembe', Color(0xFFDF8599)),
      SeasonalSwatch('Pembe Altın', Color(0xFFB97C80)),
      SeasonalSwatch('Lavanta', Color(0xFF937DA1)),
      SeasonalSwatch('Leylak Gül', Color(0xFFA6687D)),
      SeasonalSwatch('Ahududu', Color(0xFFB0345D)),
    ],
    avoidPalette: const [
      SeasonalSwatch('Turuncu Bakır', Color(0xFFD9693E)),
      SeasonalSwatch('Hardal Sarı', Color(0xFFD4A73F)),
      SeasonalSwatch('Sıcak Kiremit', Color(0xFF9F4337)),
    ],
    matchingPreset: MakeupCatalog.presets[1],
  );

  static final SeasonalColorProfile warmAutumn = SeasonalColorProfile(
    season: ColorSeason.autumn,
    internationalName: 'Warm Autumn',
    turkishName: 'Sıcak Sonbahar',
    undertoneTag: 'Sıcak & Zengin Alt Ton',
    description:
        'Altın-toprak sıcaklığınız kiremit, tarçın, sıcak bronz, zeytin altın ve mocha kahve paletiyle derin ve doğal görünür.',
    metalHarmony: 'Antik Altın & Bronz',
    bestPalette: const [
      SeasonalSwatch('Kiremit', Color(0xFF9F4337)),
      SeasonalSwatch('Tarçın Nude', Color(0xFFA66858)),
      SeasonalSwatch('Sıcak Bronz', Color(0xFF8C5A3C)),
      SeasonalSwatch('Zeytin Altın', Color(0xFF6A6845)),
      SeasonalSwatch('Mocha', Color(0xFF7A4A3E)),
      SeasonalSwatch('Bakır Işıltı', Color(0xFFA95E3C)),
    ],
    avoidPalette: const [
      SeasonalSwatch('Bebek Pembe', Color(0xFFE69AB2)),
      SeasonalSwatch('Soğuk Lavanta', Color(0xFF937DA1)),
      SeasonalSwatch('Buz Mavi', Color(0xFF8CB4DC)),
    ],
    matchingPreset: MakeupCatalog.presets[3],
  );

  static final SeasonalColorProfile coolWinter = SeasonalColorProfile(
    season: ColorSeason.winter,
    internationalName: 'Cool Winter',
    turkishName: 'Soğuk Kış',
    undertoneTag: 'Soğuk & Yüksek Kontrast',
    description:
        'Net soğuk alt tonunuz kiraz kırmızı, böğürtlen, kadife bordo, dumanlı gri ve mürdüm tonlarıyla güçlü ve çarpıcı durur.',
    metalHarmony: 'Platin & Parlak Gümüş',
    bestPalette: const [
      SeasonalSwatch('Kiraz Kırmızı', Color(0xFFB31B38)),
      SeasonalSwatch('Böğürtlen', Color(0xFF832547)),
      SeasonalSwatch('Kadife Bordo', Color(0xFF6D1D2F)),
      SeasonalSwatch('Mürdüm', Color(0xFF64233E)),
      SeasonalSwatch('Dumanlı Gri', Color(0xFF4F4D57)),
      SeasonalSwatch('Vişne Allık', Color(0xFFB15068)),
    ],
    avoidPalette: const [
      SeasonalSwatch('Sarı Bej', Color(0xFFD4B584)),
      SeasonalSwatch('Kayısı Turuncu', Color(0xFFE79A77)),
      SeasonalSwatch('Açık Somon', Color(0xFFEAAC93)),
    ],
    matchingPreset: MakeupCatalog.presets[2],
  );

  static final SeasonalColorProfile deepAutumnOlive = SeasonalColorProfile(
    season: ColorSeason.autumn,
    internationalName: 'Deep Autumn',
    turkishName: 'Derin Sonbahar (Zeytin)',
    undertoneTag: 'Zeytin (Olive) Alt Ton',
    description:
        'Zeytin alt tonun eşsiz dengesi zümrüt, zeytin altın, kiremit bronz, tarçın ve derin mürdüm tonlarıyla canlanır.',
    metalHarmony: 'Mat Altın & Bakır',
    bestPalette: const [
      SeasonalSwatch('Zeytin Altın', Color(0xFF6A6845)),
      SeasonalSwatch('Tarçın Nude', Color(0xFFA66858)),
      SeasonalSwatch('Kiremit Bronz', Color(0xFFB0634E)),
      SeasonalSwatch('Zümrüt Gece', Color(0xFF2E584B)),
      SeasonalSwatch('Kakao Kahve', Color(0xFF5D4236)),
      SeasonalSwatch('Koyu Şarap', Color(0xFF541828)),
    ],
    avoidPalette: const [
      SeasonalSwatch('Pastel Pembe', Color(0xFFF3C1D4)),
      SeasonalSwatch('Tebeşir Nude', Color(0xFFF3DDD0)),
      SeasonalSwatch('Neon Mercan', Color(0xFFFF6F61)),
    ],
    matchingPreset: MakeupCatalog.presets[4],
  );

  /// 4 Ana Mevsim profili listesi (UI'de karşılaştırma ve demo için).
  static List<SeasonalColorProfile> get fourMainSeasons => [
        warmSpring,
        coolSummer,
        warmAutumn,
        coolWinter,
      ];

  /// CIE L*a*b*, cilt alt tonu ve parlaklıktan en doğru mevsimsel profili belirler.
  static SeasonalColorProfile classify({
    required LabColor lab,
    required String undertone,
    required double luminance,
  }) {
    final lower = undertone.toLowerCase();
    final isLight = luminance >= 165.0 || lab.l >= 67.0;

    if (lower.contains('zeytin')) {
      return deepAutumnOlive;
    }
    if (lower.contains('soğuk')) {
      return isLight ? coolSummer : coolWinter;
    }
    if (lower.contains('sıcak')) {
      return isLight ? warmSpring : warmAutumn;
    }

    // Nötr alt ton: ince b* sıcaklığı ve derinliğe göre 4 mevsimden en yakınına yerleştir
    final leansWarm = lab.b >= 14.5;
    if (leansWarm) {
      return isLight ? warmSpring : warmAutumn;
    }
    return isLight ? coolSummer : coolWinter;
  }

  /// 12 Mevsim **Armocromia** alt tipi listesi (akademik genişletilmiş sınıflandırma).
  static const List<Armocromia12Profile> all12Seasons = [
    // SPRING (3)
    Armocromia12Profile(
      id: 'light_spring',
      internationalName: 'Light Spring',
      turkishName: 'Açık İlkbahar',
      parentSeason: ColorSeason.spring,
      contrastLevel: 'Düşük - Orta',
      chromaLevel: 'Aydınlık & Taze',
      bestMetals: 'Açık Sarı Altın & Şampanya',
      stylingTip:
          'Ağır koyu tonlar yerine şeftali-pembe, sıcak krem ve ince parlak dokular doğal aydınlığınızı öne çıkarır.',
      signatureColors: [
        SeasonalSwatch('Şeftali Krem', Color(0xFFF0B49E)),
        SeasonalSwatch('Açık Mercan', Color(0xFFE58C7D)),
        SeasonalSwatch('Sıcak Bal', Color(0xFFD8AF7A)),
      ],
    ),
    Armocromia12Profile(
      id: 'warm_spring',
      internationalName: 'Warm Spring',
      turkishName: 'Sıcak İlkbahar',
      parentSeason: ColorSeason.spring,
      contrastLevel: 'Orta',
      chromaLevel: 'Sıcak & Canlı',
      bestMetals: 'Parlak Sarı Altın & Rose Gold',
      stylingTip:
          'Altın tabanlı mercan, kayısı ve sıcak şampanya tonları cildinizdeki doğal sıcaklığı maksimuma çıkarır.',
      signatureColors: [
        SeasonalSwatch('Canlı Mercan', Color(0xFFD25A4D)),
        SeasonalSwatch('Kayısı', Color(0xFFE79A77)),
        SeasonalSwatch('Altın Bal', Color(0xFFC49456)),
      ],
    ),
    Armocromia12Profile(
      id: 'bright_spring',
      internationalName: 'Bright Spring',
      turkishName: 'Parlak İlkbahar',
      parentSeason: ColorSeason.spring,
      contrastLevel: 'Yüksek',
      chromaLevel: 'Yüksek Kroma & Net',
      bestMetals: 'Parlak Altın',
      stylingTip:
          'Net mercan-kırmızı rujlar ve temiz saten bitişler yüksek kontrastlı görünümünüzle mükemmel dengelenir.',
      signatureColors: [
        SeasonalSwatch('Parlak Mercan', Color(0xFFE05246)),
        SeasonalSwatch('Sıcak Şeftali', Color(0xFFEA846B)),
        SeasonalSwatch('Turkuaz Vurgu', Color(0xFF2FA3A0)),
      ],
    ),
    // SUMMER (3)
    Armocromia12Profile(
      id: 'light_summer',
      internationalName: 'Light Summer',
      turkishName: 'Açık Yaz',
      parentSeason: ColorSeason.summer,
      contrastLevel: 'Düşük',
      chromaLevel: 'Pastel & Serin',
      bestMetals: 'İnce Gümüş & Beyaz Altın',
      stylingTip:
          'Toz pembe, açık gül kurusu ve yumuşak şampanya-leylak geçişleri yorgunluk izlerini gizleyip zarafet katar.',
      signatureColors: [
        SeasonalSwatch('İnci Pembe', Color(0xFFE6B3BE)),
        SeasonalSwatch('Açık Gül', Color(0xFFD293A0)),
        SeasonalSwatch('Soğuk Şampanya', Color(0xFFD5C4C8)),
      ],
    ),
    Armocromia12Profile(
      id: 'cool_summer',
      internationalName: 'Cool Summer',
      turkishName: 'Soğuk Yaz',
      parentSeason: ColorSeason.summer,
      contrastLevel: 'Orta',
      chromaLevel: 'Soğuk & Yumuşak',
      bestMetals: 'Gümüş & Beyaz Altın',
      stylingTip:
          'Mavi alt tonlu gül kurusu, ahududu ve soğuk taupe farlar teninizi taze ve aydınlık gösterir.',
      signatureColors: [
        SeasonalSwatch('Gül Kurusu', Color(0xFFAF5762)),
        SeasonalSwatch('Ahududu', Color(0xFFB0345D)),
        SeasonalSwatch('Lavanta Taupe', Color(0xFF937DA1)),
      ],
    ),
    Armocromia12Profile(
      id: 'soft_summer',
      internationalName: 'Soft Summer',
      turkishName: 'Yumuşak Yaz',
      parentSeason: ColorSeason.summer,
      contrastLevel: 'Düşük - Orta',
      chromaLevel: 'Dumanlı & Mat',
      bestMetals: 'Mat Gümüş & Eskitilmiş Platin',
      stylingTip:
          'Küllü gül, pudra mürdüm ve yumuşak kakao tonları keskin kontrast yerine Old Money zarafeti sağlar.',
      signatureColors: [
        SeasonalSwatch('Küllü Gül', Color(0xFFA9757E)),
        SeasonalSwatch('Sisli Mürdüm', Color(0xFF7D5D6E)),
        SeasonalSwatch('Küllü Kakao', Color(0xFF836F6D)),
      ],
    ),
    // AUTUMN (3)
    Armocromia12Profile(
      id: 'soft_autumn',
      internationalName: 'Soft Autumn',
      turkishName: 'Yumuşak Sonbahar',
      parentSeason: ColorSeason.autumn,
      contrastLevel: 'Düşük - Orta',
      chromaLevel: 'Küllü Sıcak & Kadife',
      bestMetals: 'Mat Altın & Fırçalanmış Bronz',
      stylingTip:
          'Krem-bej, tarçın nude ve yumuşak kadife kahveler en doğal, pahalı ve sakin görünümü sunar.',
      signatureColors: [
        SeasonalSwatch('Kaşmir Bej', Color(0xFFCBB29B)),
        SeasonalSwatch('Tarçın Nude', Color(0xFFA66858)),
        SeasonalSwatch('Yumuşak Adaçayı', Color(0xFF7F8A72)),
      ],
    ),
    Armocromia12Profile(
      id: 'warm_autumn',
      internationalName: 'Warm Autumn',
      turkishName: 'Sıcak Sonbahar',
      parentSeason: ColorSeason.autumn,
      contrastLevel: 'Orta',
      chromaLevel: 'Zengin Toprak',
      bestMetals: 'Antik Altın & Bakır',
      stylingTip:
          'Kiremit, bakır ve sıcak bronz pigmentler teninizdeki altın ışıltıyı doğal olarak canlandırır.',
      signatureColors: [
        SeasonalSwatch('Kiremit', Color(0xFF9F4337)),
        SeasonalSwatch('Sıcak Bronz', Color(0xFF8C5A3C)),
        SeasonalSwatch('Bakır', Color(0xFFA95E3C)),
      ],
    ),
    Armocromia12Profile(
      id: 'deep_autumn',
      internationalName: 'Deep Autumn',
      turkishName: 'Derin Sonbahar',
      parentSeason: ColorSeason.autumn,
      contrastLevel: 'Yüksek',
      chromaLevel: 'Derin & Doygun',
      bestMetals: 'Zengin Altın & Antik Bronz',
      stylingTip:
          'Espresso kahve, koyu şarap, kiremit-bordo ve zeytin altın tonları güçlü bir derinlik yaratır.',
      signatureColors: [
        SeasonalSwatch('Koyu Kiremit', Color(0xFF82332D)),
        SeasonalSwatch('Espresso', Color(0xFF5D4236)),
        SeasonalSwatch('Zeytin Altın', Color(0xFF6A6845)),
      ],
    ),
    // WINTER (3)
    Armocromia12Profile(
      id: 'cool_winter',
      internationalName: 'Cool Winter',
      turkishName: 'Soğuk Kış',
      parentSeason: ColorSeason.winter,
      contrastLevel: 'Yüksek',
      chromaLevel: 'Buzlu & Net Soğuk',
      bestMetals: 'Parlak Gümüş & Platin',
      stylingTip:
          'Mavi alt tonlu kiraz kırmızısı ve soğuk dumanlı griler net kontrastınızla bütünleşir.',
      signatureColors: [
        SeasonalSwatch('Kiraz Kırmızı', Color(0xFFB31B38)),
        SeasonalSwatch('Böğürtlen', Color(0xFF832547)),
        SeasonalSwatch('Dumanlı Gri', Color(0xFF4F4D57)),
      ],
    ),
    Armocromia12Profile(
      id: 'deep_winter',
      internationalName: 'Deep Winter',
      turkishName: 'Derin Kış',
      parentSeason: ColorSeason.winter,
      contrastLevel: 'Çok Yüksek',
      chromaLevel: 'Derin & Çarpıcı',
      bestMetals: 'Platin & Beyaz Altın',
      stylingTip:
          'Kadife bordo, koyu mürdüm ve net espresso kaş tonlarıyla çarpıcı ve modern bir kontrast elde edersiniz.',
      signatureColors: [
        SeasonalSwatch('Kadife Bordo', Color(0xFF6D1D2F)),
        SeasonalSwatch('Koyu Mürdüm', Color(0xFF541828)),
        SeasonalSwatch('Antrasit', Color(0xFF2D2B34)),
      ],
    ),
    Armocromia12Profile(
      id: 'bright_winter',
      internationalName: 'Bright Winter',
      turkishName: 'Parlak Kış',
      parentSeason: ColorSeason.winter,
      contrastLevel: 'Çok Yüksek',
      chromaLevel: 'Yüksek Kroma & Kristal',
      bestMetals: 'Parlak Platin & Gümüş',
      stylingTip:
          'Temiz kırmızı, parlak fuşya-vişne ve net parlak (glossy) dudak dokuları enerjinizi öne çıkarır.',
      signatureColors: [
        SeasonalSwatch('Kristal Kırmızı', Color(0xFFC41E3A)),
        SeasonalSwatch('Vişne Fuşya', Color(0xFFB6245C)),
        SeasonalSwatch('Saf İnci', Color(0xFFEBE8EE)),
      ],
    ),
  ];

  /// CIE L*a*b* parlaklık (`L*`), kroma (`C* = √(a*² + b*²)`) ve alt tondan
  /// **12 Mevsim Armocromia** alt tipini belirler.
  static Armocromia12Profile classify12Season({
    required LabColor lab,
    required String undertone,
    required double luminance,
  }) {
    final parent = classify(
      lab: lab,
      undertone: undertone,
      luminance: luminance,
    );
    final chroma = math.sqrt(lab.a * lab.a + lab.b * lab.b);
    final lower = undertone.toLowerCase();

    final String id;
    switch (parent.season) {
      case ColorSeason.spring:
        if (chroma >= 23.0 && lab.l < 78.0) {
          id = 'bright_spring';
        } else if (lab.l >= 73.0 || luminance >= 198.0) {
          id = 'light_spring';
        } else {
          id = 'warm_spring';
        }
      case ColorSeason.summer:
        if (chroma < 12.5) {
          id = 'soft_summer';
        } else if (lab.l >= 73.0 || luminance >= 198.0) {
          id = 'light_summer';
        } else {
          id = 'cool_summer';
        }
      case ColorSeason.autumn:
        if (lower.contains('zeytin') || lab.l <= 52.0 || luminance <= 130.0) {
          id = 'deep_autumn';
        } else if (chroma < 16.5) {
          id = 'soft_autumn';
        } else {
          id = 'warm_autumn';
        }
      case ColorSeason.winter:
        if (chroma >= 20.0) {
          id = 'bright_winter';
        } else if (lab.l <= 45.0 || luminance <= 112.0) {
          id = 'deep_winter';
        } else {
          id = 'cool_winter';
        }
    }

    return all12Seasons.firstWhere(
      (s) => s.id == id,
      orElse: () => all12Seasons[4],
    );
  }
}

/// 12 Mevsim **Armocromia** alt tipi profili.
class Armocromia12Profile {
  final String id;
  final String internationalName;
  final String turkishName;
  final ColorSeason parentSeason;
  final String contrastLevel;
  final String chromaLevel;
  final String bestMetals;
  final String stylingTip;
  final List<SeasonalSwatch> signatureColors;

  const Armocromia12Profile({
    required this.id,
    required this.internationalName,
    required this.turkishName,
    required this.parentSeason,
    required this.contrastLevel,
    required this.chromaLevel,
    required this.bestMetals,
    required this.stylingTip,
    required this.signatureColors,
  });

  String get displayTitle => '$internationalName · $turkishName';
}
