import 'package:material_ui/material_ui.dart';

/// Kozmetik ürünün yüzey/bitiş dokusu (gerçekçi katalog ve AR render için).
enum MakeupFinish {
  matte,
  satin,
  luminous,
  natural;

  String get label {
    switch (this) {
      case MakeupFinish.matte:
        return 'Mat';
      case MakeupFinish.satin:
        return 'Saten';
      case MakeupFinish.luminous:
        return 'Işıltılı';
      case MakeupFinish.natural:
        return 'Doğal';
    }
  }
}

/// Tek bir kozmetik renk tonu seçeneği.
class MakeupColorOption {
  final String id;
  final String code;
  final String name;
  final String subtitle;
  final Color color;
  final MakeupFinish finish;

  const MakeupColorOption({
    required this.id,
    required this.code,
    required this.name,
    required this.subtitle,
    required this.color,
    this.finish = MakeupFinish.natural,
  });
}

/// Birden fazla kozmetik kategorisinin dengeli kombinasyonundan oluşan hazır stil.
class MakeupPreset {
  final String id;
  final String name;
  final String description;

  final Color? foundationColor;
  final double foundationIntensity;
  final Color? concealerColor;
  final double concealerIntensity;
  final Color? contourColor;
  final double contourIntensity;
  final Color? eyebrowColor;
  final double eyebrowIntensity;

  final Color? lipLinerColor;
  final double lipLinerIntensity;
  final Color lipColor;
  final double lipIntensity;
  final Color blushColor;
  final double blushIntensity;
  final Color eyeshadowColor;
  final double eyeshadowIntensity;

  const MakeupPreset({
    required this.id,
    required this.name,
    required this.description,
    this.foundationColor,
    this.foundationIntensity = 0.0,
    this.concealerColor,
    this.concealerIntensity = 0.0,
    this.contourColor,
    this.contourIntensity = 0.0,
    this.eyebrowColor,
    this.eyebrowIntensity = 0.0,
    this.lipLinerColor,
    this.lipLinerIntensity = 0.0,
    required this.lipColor,
    required this.lipIntensity,
    required this.blushColor,
    required this.blushIntensity,
    required this.eyeshadowColor,
    required this.eyeshadowIntensity,
  });
}

/// Gerçek kozmetik katalog standartlarında genişletilmiş renk paletleri ve hazır stiller.
class MakeupCatalog {
  const MakeupCatalog._();

  // --- FONDÖTEN (12 gerçek ten tonu) ---
  static const List<MakeupColorOption> foundationColors = [
    MakeupColorOption(
      id: 'fnd_01',
      code: '01',
      name: 'Porselen',
      subtitle: 'Soğuk',
      color: Color(0xFFF3DDD0),
      finish: MakeupFinish.natural,
    ),
    MakeupColorOption(
      id: 'fnd_02',
      code: '02',
      name: 'Fildişi',
      subtitle: 'Nötr',
      color: Color(0xFFEED3BE),
      finish: MakeupFinish.natural,
    ),
    MakeupColorOption(
      id: 'fnd_03',
      code: '03',
      name: 'Açık Bej',
      subtitle: 'Sıcak',
      color: Color(0xFFE5C4A8),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'fnd_04',
      code: '04',
      name: 'Doğal Bej',
      subtitle: 'Nötr',
      color: Color(0xFFDAB496),
      finish: MakeupFinish.natural,
    ),
    MakeupColorOption(
      id: 'fnd_05',
      code: '05',
      name: 'Sıcak Kum',
      subtitle: 'Sıcak',
      color: Color(0xFFCEA381),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'fnd_06',
      code: '06',
      name: 'Altın Buğday',
      subtitle: 'Sıcak',
      color: Color(0xFFC0906C),
      finish: MakeupFinish.luminous,
    ),
    MakeupColorOption(
      id: 'fnd_07',
      code: '07',
      name: 'Bal Bronz',
      subtitle: 'Nötr',
      color: Color(0xFFA97856),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'fnd_08',
      code: '08',
      name: 'Karamel',
      subtitle: 'Sıcak',
      color: Color(0xFF8F5E40),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'fnd_09',
      code: '09',
      name: 'Derin Espresso',
      subtitle: 'Nötr',
      color: Color(0xFF6B432E),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'fnd_10',
      code: '10',
      name: 'Zeytin Bej',
      subtitle: 'Zeytin',
      color: Color(0xFFC8A687),
      finish: MakeupFinish.natural,
    ),
    MakeupColorOption(
      id: 'fnd_11',
      code: '11',
      name: 'Sıcak Zeytin',
      subtitle: 'Zeytin',
      color: Color(0xFFB48C6A),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'fnd_12',
      code: '12',
      name: 'Koyu Kakao',
      subtitle: 'Sıcak',
      color: Color(0xFF563424),
      finish: MakeupFinish.matte,
    ),
  ];

  // --- KAPATICI (9 aydınlatıcı ve nötrleyici göz altı tonu) ---
  static const List<MakeupColorOption> concealerColors = [
    MakeupColorOption(
      id: 'cnc_01',
      code: '01',
      name: 'Aydınlık Porselen',
      subtitle: 'Soğuk',
      color: Color(0xFFFAF0E6),
      finish: MakeupFinish.luminous,
    ),
    MakeupColorOption(
      id: 'cnc_02',
      code: '02',
      name: 'Krem Fildişi',
      subtitle: 'Nötr',
      color: Color(0xFFF5E3D3),
      finish: MakeupFinish.luminous,
    ),
    MakeupColorOption(
      id: 'cnc_03',
      code: '03',
      name: 'Şeftali Nötr',
      subtitle: 'Sıcak',
      color: Color(0xFFF0D4BD),
      finish: MakeupFinish.natural,
    ),
    MakeupColorOption(
      id: 'cnc_04',
      code: '04',
      name: 'Açık Bal',
      subtitle: 'Sıcak',
      color: Color(0xFFE4C0A2),
      finish: MakeupFinish.natural,
    ),
    MakeupColorOption(
      id: 'cnc_05',
      code: '05',
      name: 'Altın Bej',
      subtitle: 'Nötr',
      color: Color(0xFFD2A684),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'cnc_06',
      code: '06',
      name: 'Sıcak Karamel',
      subtitle: 'Sıcak',
      color: Color(0xFFB3815D),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'cnc_07',
      code: '07',
      name: 'Somon Düzeltici',
      subtitle: 'Sıcak',
      color: Color(0xFFEAAC93),
      finish: MakeupFinish.natural,
    ),
    MakeupColorOption(
      id: 'cnc_08',
      code: '08',
      name: 'Zeytin Nötr',
      subtitle: 'Zeytin',
      color: Color(0xFFCBA684),
      finish: MakeupFinish.natural,
    ),
    MakeupColorOption(
      id: 'cnc_09',
      code: '09',
      name: 'Derin Bronz',
      subtitle: 'Nötr',
      color: Color(0xFF916143),
      finish: MakeupFinish.satin,
    ),
  ];

  // --- KONTÜR / BRONZER (8 mat ve saten gölgelendirme tonu) ---
  static const List<MakeupColorOption> contourColors = [
    MakeupColorOption(
      id: 'cnt_01',
      code: '01',
      name: 'Açık Küllü',
      subtitle: 'Soğuk Mat',
      color: Color(0xFFB39B8B),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'cnt_02',
      code: '02',
      name: 'Soğuk Taupe',
      subtitle: 'Soğuk Mat',
      color: Color(0xFF9C8373),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'cnt_03',
      code: '03',
      name: 'Altın Kum',
      subtitle: 'Sıcak Saten',
      color: Color(0xFFB68C68),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'cnt_04',
      code: '04',
      name: 'Sıcak Bronz',
      subtitle: 'Sıcak Mat',
      color: Color(0xFFA0704E),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'cnt_05',
      code: '05',
      name: 'Karamel Kontür',
      subtitle: 'Nötr Mat',
      color: Color(0xFF8C6248),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'cnt_06',
      code: '06',
      name: 'Tarçın Bronz',
      subtitle: 'Sıcak Saten',
      color: Color(0xFF8B583E),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'cnt_07',
      code: '07',
      name: 'Derin Kakao',
      subtitle: 'Nötr Mat',
      color: Color(0xFF6B4836),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'cnt_08',
      code: '08',
      name: 'Espresso Gölge',
      subtitle: 'Soğuk Mat',
      color: Color(0xFF4F372C),
      finish: MakeupFinish.matte,
    ),
  ];

  // --- KAŞ (8 doğal kaş tonu) ---
  static const List<MakeupColorOption> eyebrowColors = [
    MakeupColorOption(
      id: 'brw_01',
      code: '01',
      name: 'Açık Küllü',
      subtitle: 'Soğuk',
      color: Color(0xFF8B7765),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'brw_02',
      code: '02',
      name: 'Doğal Kumral',
      subtitle: 'Nötr',
      color: Color(0xFF6F5643),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'brw_03',
      code: '03',
      name: 'Sıcak Kahve',
      subtitle: 'Sıcak',
      color: Color(0xFF5D3F2E),
      finish: MakeupFinish.natural,
    ),
    MakeupColorOption(
      id: 'brw_04',
      code: '04',
      name: 'Koyu Kahve',
      subtitle: 'Nötr',
      color: Color(0xFF422F26),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'brw_05',
      code: '05',
      name: 'Espresso',
      subtitle: 'Soğuk',
      color: Color(0xFF2E221D),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'brw_06',
      code: '06',
      name: 'Yumuşak Siyah',
      subtitle: 'Nötr',
      color: Color(0xFF1F1C1E),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'brw_07',
      code: '07',
      name: 'Altın Sarı',
      subtitle: 'Sıcak',
      color: Color(0xFFA38866),
      finish: MakeupFinish.natural,
    ),
    MakeupColorOption(
      id: 'brw_08',
      code: '08',
      name: 'Kızıl Kahve',
      subtitle: 'Sıcak',
      color: Color(0xFF744532),
      finish: MakeupFinish.natural,
    ),
  ];

  // --- GÖZ FARI (14 kozmetik far tonu) ---
  static const List<MakeupColorOption> eyeshadowColors = [
    MakeupColorOption(
      id: 'eye_01',
      code: '01',
      name: 'Şampanya',
      subtitle: 'Işıltılı',
      color: Color(0xFFCDA98E),
      finish: MakeupFinish.luminous,
    ),
    MakeupColorOption(
      id: 'eye_02',
      code: '02',
      name: 'Sıcak Bronz',
      subtitle: 'Saten',
      color: Color(0xFF8C5A3C),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'eye_03',
      code: '03',
      name: 'Pembe Altın',
      subtitle: 'Işıltılı',
      color: Color(0xFFB97C80),
      finish: MakeupFinish.luminous,
    ),
    MakeupColorOption(
      id: 'eye_04',
      code: '04',
      name: 'Bakır Işıltı',
      subtitle: 'Işıltılı',
      color: Color(0xFFA95E3C),
      finish: MakeupFinish.luminous,
    ),
    MakeupColorOption(
      id: 'eye_05',
      code: '05',
      name: 'Dumanlı Gri',
      subtitle: 'Mat',
      color: Color(0xFF4F4D57),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'eye_06',
      code: '06',
      name: 'Mürdüm',
      subtitle: 'Saten',
      color: Color(0xFF6B415E),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'eye_07',
      code: '07',
      name: 'Zeytin Altın',
      subtitle: 'Işıltılı',
      color: Color(0xFF6A6845),
      finish: MakeupFinish.luminous,
    ),
    MakeupColorOption(
      id: 'eye_08',
      code: '08',
      name: 'Kakao Kahve',
      subtitle: 'Mat',
      color: Color(0xFF5D4236),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'eye_09',
      code: '09',
      name: 'Lavanta Işıltı',
      subtitle: 'Işıltılı',
      color: Color(0xFF937DA1),
      finish: MakeupFinish.luminous,
    ),
    MakeupColorOption(
      id: 'eye_10',
      code: '10',
      name: 'Bordo Kadife',
      subtitle: 'Mat',
      color: Color(0xFF6B2D3E),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'eye_11',
      code: '11',
      name: 'Zümrüt Gece',
      subtitle: 'Saten',
      color: Color(0xFF2E584B),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'eye_12',
      code: '12',
      name: 'Lacivert Gece',
      subtitle: 'Saten',
      color: Color(0xFF2D3C5E),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'eye_13',
      code: '13',
      name: 'Altın Bal',
      subtitle: 'Işıltılı',
      color: Color(0xFFC49456),
      finish: MakeupFinish.luminous,
    ),
    MakeupColorOption(
      id: 'eye_14',
      code: '14',
      name: 'Soğuk Taupe',
      subtitle: 'Mat',
      color: Color(0xFF7E6F6B),
      finish: MakeupFinish.matte,
    ),
  ];

  // --- ALLIK (12 kozmetik allık tonu) ---
  static const List<MakeupColorOption> blushColors = [
    MakeupColorOption(
      id: 'bls_01',
      code: '01',
      name: 'Şeftali',
      subtitle: 'Doğal',
      color: Color(0xFFE08B74),
      finish: MakeupFinish.natural,
    ),
    MakeupColorOption(
      id: 'bls_02',
      code: '02',
      name: 'Toz Pembe',
      subtitle: 'Saten',
      color: Color(0xFFDF8599),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'bls_03',
      code: '03',
      name: 'Gül Yaprağı',
      subtitle: 'Mat',
      color: Color(0xFFC86C7E),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'bls_04',
      code: '04',
      name: 'Bronz Gül',
      subtitle: 'Saten',
      color: Color(0xFFC17260),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'bls_05',
      code: '05',
      name: 'Canlı Mercan',
      subtitle: 'Işıltılı',
      color: Color(0xFFE26D62),
      finish: MakeupFinish.luminous,
    ),
    MakeupColorOption(
      id: 'bls_06',
      code: '06',
      name: 'Vişne',
      subtitle: 'Mat',
      color: Color(0xFFB15068),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'bls_07',
      code: '07',
      name: 'Kiremit Bronz',
      subtitle: 'Mat',
      color: Color(0xFFB0634E),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'bls_08',
      code: '08',
      name: 'Kayısı Işıltı',
      subtitle: 'Işıltılı',
      color: Color(0xFFE79A77),
      finish: MakeupFinish.luminous,
    ),
    MakeupColorOption(
      id: 'bls_09',
      code: '09',
      name: 'Bebek Pembe',
      subtitle: 'Doğal',
      color: Color(0xFFE69AB2),
      finish: MakeupFinish.natural,
    ),
    MakeupColorOption(
      id: 'bls_10',
      code: '10',
      name: 'Mürdüm Gül',
      subtitle: 'Saten',
      color: Color(0xFF9B4F6B),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'bls_11',
      code: '11',
      name: 'Tarçın Allık',
      subtitle: 'Mat',
      color: Color(0xFFB86B55),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'bls_12',
      code: '12',
      name: 'Güneş Bronz',
      subtitle: 'Işıltılı',
      color: Color(0xFFC27955),
      finish: MakeupFinish.luminous,
    ),
  ];

  // --- DUDAK KALEMİ (10 doğal çerçeve & ombré tonu) ---
  static const List<MakeupColorOption> lipLinerColors = [
    MakeupColorOption(
      id: 'lnr_01',
      code: '01',
      name: 'Doğal Nude',
      subtitle: 'Mat',
      color: Color(0xFFA8786A),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'lnr_02',
      code: '02',
      name: 'Pembe Nude',
      subtitle: 'Mat',
      color: Color(0xFFA96973),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'lnr_03',
      code: '03',
      name: 'Gül Kurusu',
      subtitle: 'Mat',
      color: Color(0xFF934855),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'lnr_04',
      code: '04',
      name: 'Tarçın Nude',
      subtitle: 'Mat',
      color: Color(0xFF8E5446),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'lnr_05',
      code: '05',
      name: 'Sıcak Kahve',
      subtitle: 'Mat',
      color: Color(0xFF724638),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'lnr_06',
      code: '06',
      name: 'Koyu Mocha',
      subtitle: 'Mat',
      color: Color(0xFF5A342B),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'lnr_07',
      code: '07',
      name: 'Klasik Kırmızı',
      subtitle: 'Mat',
      color: Color(0xFF8E1624),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'lnr_08',
      code: '08',
      name: 'Kiremit',
      subtitle: 'Mat',
      color: Color(0xFF84352B),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'lnr_09',
      code: '09',
      name: 'Mürdüm',
      subtitle: 'Mat',
      color: Color(0xFF541C35),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'lnr_10',
      code: '10',
      name: 'Kadife Bordo',
      subtitle: 'Mat',
      color: Color(0xFF561525),
      finish: MakeupFinish.matte,
    ),
  ];

  // --- RUJ (16 gerçek kozmetik ruj tonu) ---
  static const List<MakeupColorOption> lipColors = [
    MakeupColorOption(
      id: 'lip_101',
      code: '101',
      name: 'Gül Kurusu',
      subtitle: 'Saten',
      color: Color(0xFFAF5762),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'lip_102',
      code: '102',
      name: 'Klasik Kırmızı',
      subtitle: 'Mat',
      color: Color(0xFFA81D2C),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'lip_103',
      code: '103',
      name: 'Kiremit',
      subtitle: 'Mat',
      color: Color(0xFF9F4337),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'lip_104',
      code: '104',
      name: 'Kadife Bordo',
      subtitle: 'Mat',
      color: Color(0xFF6D1D2F),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'lip_105',
      code: '105',
      name: 'Tarçın Nude',
      subtitle: 'Saten',
      color: Color(0xFFA66858),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'lip_106',
      code: '106',
      name: 'Pembe Nude',
      subtitle: 'Saten',
      color: Color(0xFFC37E86),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'lip_107',
      code: '107',
      name: 'Mercan',
      subtitle: 'Işıltılı',
      color: Color(0xFFD25A4D),
      finish: MakeupFinish.luminous,
    ),
    MakeupColorOption(
      id: 'lip_108',
      code: '108',
      name: 'Şeftali Nude',
      subtitle: 'Doğal',
      color: Color(0xFFC27C6A),
      finish: MakeupFinish.natural,
    ),
    MakeupColorOption(
      id: 'lip_109',
      code: '109',
      name: 'Böğürtlen',
      subtitle: 'Saten',
      color: Color(0xFF832547),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'lip_110',
      code: '110',
      name: 'Mürdüm',
      subtitle: 'Mat',
      color: Color(0xFF64233E),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'lip_111',
      code: '111',
      name: 'Kiraz Kırmızı',
      subtitle: 'Saten',
      color: Color(0xFFB31B38),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'lip_112',
      code: '112',
      name: 'Mocha Kahve',
      subtitle: 'Mat',
      color: Color(0xFF7A4A3E),
      finish: MakeupFinish.matte,
    ),
    MakeupColorOption(
      id: 'lip_113',
      code: '113',
      name: 'Karamelli Nude',
      subtitle: 'Saten',
      color: Color(0xFFB1745A),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'lip_114',
      code: '114',
      name: 'Ahududu',
      subtitle: 'Işıltılı',
      color: Color(0xFFB0345D),
      finish: MakeupFinish.luminous,
    ),
    MakeupColorOption(
      id: 'lip_115',
      code: '115',
      name: 'Leylak Gül',
      subtitle: 'Saten',
      color: Color(0xFFA6687D),
      finish: MakeupFinish.satin,
    ),
    MakeupColorOption(
      id: 'lip_116',
      code: '116',
      name: 'Koyu Şarap',
      subtitle: 'Mat',
      color: Color(0xFF541828),
      finish: MakeupFinish.matte,
    ),
  ];

  // --- HAZIR STİLLER (8 tam yüz kombinasyonu) ---
  static const List<MakeupPreset> presets = [
    MakeupPreset(
      id: 'preset_natural',
      name: 'Doğal Günlük',
      description: 'Hafif ten eşitleme ve şeftali nude dokunuş',
      foundationColor: Color(0xFFDAB496),
      foundationIntensity: 0.30,
      concealerColor: Color(0xFFF0D4BD),
      concealerIntensity: 0.35,
      eyebrowColor: Color(0xFF6F5643),
      eyebrowIntensity: 0.35,
      lipColor: Color(0xFFC27C6A),
      lipIntensity: 0.45,
      blushColor: Color(0xFFE08B74),
      blushIntensity: 0.35,
      eyeshadowColor: Color(0xFFCDA98E),
      eyeshadowIntensity: 0.30,
    ),
    MakeupPreset(
      id: 'preset_romantic',
      name: 'Romantik Gül',
      description: 'Pembe altın far, toz pembe allık ve gül kurusu ruj',
      foundationColor: Color(0xFFEED3BE),
      foundationIntensity: 0.35,
      concealerColor: Color(0xFFF5E3D3),
      concealerIntensity: 0.40,
      eyebrowColor: Color(0xFF5D3F2E),
      eyebrowIntensity: 0.40,
      lipColor: Color(0xFFAF5762),
      lipIntensity: 0.62,
      blushColor: Color(0xFFDF8599),
      blushIntensity: 0.45,
      eyeshadowColor: Color(0xFFB97C80),
      eyeshadowIntensity: 0.45,
    ),
    MakeupPreset(
      id: 'preset_glam',
      name: 'Gece Şıklığı',
      description: 'Dumanlı göz farı, belirgin kaş ve klasik kırmızı dudak',
      foundationColor: Color(0xFFDAB496),
      foundationIntensity: 0.45,
      concealerColor: Color(0xFFF5E3D3),
      concealerIntensity: 0.50,
      contourColor: Color(0xFF8C6248),
      contourIntensity: 0.42,
      eyebrowColor: Color(0xFF422F26),
      eyebrowIntensity: 0.55,
      lipLinerColor: Color(0xFF8E1624),
      lipLinerIntensity: 0.52,
      lipColor: Color(0xFFA81D2C),
      lipIntensity: 0.78,
      blushColor: Color(0xFFC17260),
      blushIntensity: 0.42,
      eyeshadowColor: Color(0xFF4F4D57),
      eyeshadowIntensity: 0.60,
    ),
    MakeupPreset(
      id: 'preset_warm_bronze',
      name: 'Sıcak Bronz',
      description: 'Bronz ışıltı, kiremit allık ve mercan dudaklar',
      foundationColor: Color(0xFFCEA381),
      foundationIntensity: 0.38,
      concealerColor: Color(0xFFE4C0A2),
      concealerIntensity: 0.40,
      eyebrowColor: Color(0xFF5D3F2E),
      eyebrowIntensity: 0.45,
      lipColor: Color(0xFFD25A4D),
      lipIntensity: 0.60,
      blushColor: Color(0xFFB0634E),
      blushIntensity: 0.45,
      eyeshadowColor: Color(0xFF8C5A3C),
      eyeshadowIntensity: 0.55,
    ),
    MakeupPreset(
      id: 'preset_soft_matte',
      name: 'Yumuşak Mat',
      description: 'Kadife tarçın dudak, kakao far ve belirgin kaşlar',
      foundationColor: Color(0xFFE5C4A8),
      foundationIntensity: 0.42,
      concealerColor: Color(0xFFF0D4BD),
      concealerIntensity: 0.45,
      eyebrowColor: Color(0xFF422F26),
      eyebrowIntensity: 0.50,
      lipColor: Color(0xFFA66858),
      lipIntensity: 0.65,
      blushColor: Color(0xFFC86C7E),
      blushIntensity: 0.40,
      eyeshadowColor: Color(0xFF5D4236),
      eyeshadowIntensity: 0.48,
    ),
    MakeupPreset(
      id: 'preset_latte',
      name: 'Latte Makyaj',
      description: 'Sıcak altın bal far, güneş bronz allık ve mocha dudaklar',
      foundationColor: Color(0xFFCEA381),
      foundationIntensity: 0.42,
      concealerColor: Color(0xFFE4C0A2),
      concealerIntensity: 0.45,
      contourColor: Color(0xFFA0704E),
      contourIntensity: 0.45,
      eyebrowColor: Color(0xFF5D3F2E),
      eyebrowIntensity: 0.50,
      lipLinerColor: Color(0xFF5A342B),
      lipLinerIntensity: 0.50,
      lipColor: Color(0xFF7A4A3E),
      lipIntensity: 0.72,
      blushColor: Color(0xFFC27955),
      blushIntensity: 0.48,
      eyeshadowColor: Color(0xFFC49456),
      eyeshadowIntensity: 0.58,
    ),
    MakeupPreset(
      id: 'preset_berry',
      name: 'Vişne Cazibesi',
      description: 'Mürdüm gözler, gül allık ve canlı ahududu dudaklar',
      foundationColor: Color(0xFFF3DDD0),
      foundationIntensity: 0.38,
      concealerColor: Color(0xFFFAF0E6),
      concealerIntensity: 0.42,
      eyebrowColor: Color(0xFF422F26),
      eyebrowIntensity: 0.48,
      lipColor: Color(0xFFB0345D),
      lipIntensity: 0.75,
      blushColor: Color(0xFF9B4F6B),
      blushIntensity: 0.44,
      eyeshadowColor: Color(0xFF6B415E),
      eyeshadowIntensity: 0.54,
    ),
    MakeupPreset(
      id: 'preset_bridal',
      name: 'Gelin & Özel Gün',
      description: 'Aydınlık porselen ten, şampanya ışıltısı ve kiraz dudaklar',
      foundationColor: Color(0xFFEED3BE),
      foundationIntensity: 0.44,
      concealerColor: Color(0xFFF5E3D3),
      concealerIntensity: 0.52,
      eyebrowColor: Color(0xFF6F5643),
      eyebrowIntensity: 0.44,
      lipColor: Color(0xFFB31B38),
      lipIntensity: 0.70,
      blushColor: Color(0xFFE69AB2),
      blushIntensity: 0.46,
      eyeshadowColor: Color(0xFFCDA98E),
      eyeshadowIntensity: 0.52,
    ),
  ];

  /// Renk değerinden katalogtaki bitiş tipini (Mat/Saten/Işıltılı) bulur.
  static MakeupFinish finishForColor(Color color, List<MakeupColorOption> list) {
    final target = color.toARGB32();
    for (final opt in list) {
      if (opt.color.toARGB32() == target) return opt.finish;
    }
    return MakeupFinish.satin;
  }
}
