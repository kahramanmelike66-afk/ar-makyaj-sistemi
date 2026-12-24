import 'package:material_ui/material_ui.dart';
import 'makeup_palette.dart';

/// Kullanıcının seçeceği kombin / kıyafet renk seçeneği.
class OutfitColorOption {
  final String id;
  final String name;
  final Color color;
  final bool isNeutral;

  const OutfitColorOption({
    required this.id,
    required this.name,
    required this.color,
    this.isNeutral = false,
  });
}

/// Gidilecek lokasyonun ışık ve ambiyans profili.
class LocationAmbience {
  final String id;
  final String name;
  final String lightingSummary;
  final IconData icon;

  /// Ortam ışığına göre önerilen yoğunluk çarpanı (0.5 - 1.15).
  final double intensityFactor;

  /// Bu ambiyansa en uygun yüzey bitişleri.
  final List<MakeupFinish> preferredFinishes;

  /// Ortamın renk sıcaklığı (sıcak loş ışık vs soğuk beyaz/gün ışığı).
  final bool isWarmDimLight;
  final bool isDramaticEvening;

  const LocationAmbience({
    required this.id,
    required this.name,
    required this.lightingSummary,
    required this.icon,
    required this.intensityFactor,
    required this.preferredFinishes,
    this.isWarmDimLight = false,
    this.isDramaticEvening = false,
  });
}

/// Kombin rengi ve lokasyon ambiyansı seçenek kataloğu.
class StyleContextCatalog {
  const StyleContextCatalog._();

  static const List<OutfitColorOption> outfitColors = [
    OutfitColorOption(
      id: 'out_black',
      name: 'Siyah',
      color: Color(0xFF1A191D),
      isNeutral: true,
    ),
    OutfitColorOption(
      id: 'out_white',
      name: 'Beyaz / Ekru',
      color: Color(0xFFF3EFE8),
      isNeutral: true,
    ),
    OutfitColorOption(
      id: 'out_beige',
      name: 'Bej / Vizon',
      color: Color(0xFFCBB69E),
      isNeutral: true,
    ),
    OutfitColorOption(
      id: 'out_red',
      name: 'Kırmızı / Bordo',
      color: Color(0xFF9B1F2E),
    ),
    OutfitColorOption(
      id: 'out_navy',
      name: 'Lacivert',
      color: Color(0xFF1E325C),
    ),
    OutfitColorOption(
      id: 'out_emerald',
      name: 'Zümrüt / Haki',
      color: Color(0xFF235743),
    ),
    OutfitColorOption(
      id: 'out_blush',
      name: 'Pudra / Gül',
      color: Color(0xFFD99AA8),
    ),
    OutfitColorOption(
      id: 'out_lavender',
      name: 'Lila / Mor',
      color: Color(0xFF8B6BA6),
    ),
    OutfitColorOption(
      id: 'out_brown',
      name: 'Kahve / Taba',
      color: Color(0xFF7B4D34),
    ),
    OutfitColorOption(
      id: 'out_gold',
      name: 'Altın / Şampanya',
      color: Color(0xFFD1AE6C),
    ),
    OutfitColorOption(
      id: 'out_pink',
      name: 'Fuşya / Pembe',
      color: Color(0xFFC73B75),
    ),
    OutfitColorOption(
      id: 'out_sky',
      name: 'Mavi / Kot',
      color: Color(0xFF5B87B5),
    ),
    OutfitColorOption(
      id: 'out_orange',
      name: 'Turuncu / Mercan',
      color: Color(0xFFD9693E),
    ),
    OutfitColorOption(
      id: 'out_yellow',
      name: 'Sarı / Hardal',
      color: Color(0xFFD4A73F),
    ),
    OutfitColorOption(
      id: 'out_gray',
      name: 'Gri / Antrasit',
      color: Color(0xFF5A5D66),
      isNeutral: true,
    ),
    OutfitColorOption(
      id: 'out_silver',
      name: 'Gümüş / Metalik',
      color: Color(0xFFBFC4CE),
      isNeutral: true,
    ),
  ];

  static const List<LocationAmbience> locations = [
    LocationAmbience(
      id: 'loc_day_cafe',
      name: 'Gün Işığı / Kafe',
      lightingSummary: 'Doğal gün ışığı · Hafif ve taze görünüm idealdir',
      icon: Icons.wb_sunny_outlined,
      intensityFactor: 0.72,
      preferredFinishes: [MakeupFinish.natural, MakeupFinish.satin],
    ),
    LocationAmbience(
      id: 'loc_office',
      name: 'Ofis / Üniversite',
      lightingSummary: 'Beyaz iç mekan ışığı · Dengeli, zarif ve temiz tonlar',
      icon: Icons.business_center_outlined,
      intensityFactor: 0.78,
      preferredFinishes: [MakeupFinish.matte, MakeupFinish.natural],
    ),
    LocationAmbience(
      id: 'loc_dinner',
      name: 'Akşam Yemeği / Restoran',
      lightingSummary: 'Sıcak loş ışık · Belirgin saten/kadife tonlar öne çıkar',
      icon: Icons.restaurant_rounded,
      intensityFactor: 0.94,
      preferredFinishes: [MakeupFinish.satin, MakeupFinish.luminous],
      isWarmDimLight: true,
    ),
    LocationAmbience(
      id: 'loc_party',
      name: 'Gece Daveti / Mezuniyet',
      lightingSummary: 'Düşük spot ışığı · Yüksek pigment ve ışıltılı kontrast',
      icon: Icons.nightlife_rounded,
      intensityFactor: 1.05,
      preferredFinishes: [MakeupFinish.luminous, MakeupFinish.matte],
      isWarmDimLight: true,
      isDramaticEvening: true,
    ),
    LocationAmbience(
      id: 'loc_outdoor',
      name: 'Sahil / Açık Hava',
      lightingSummary: 'Parlak güneş · Bronz, şeftali ve mercan tonları parlar',
      icon: Icons.beach_access_outlined,
      intensityFactor: 0.75,
      preferredFinishes: [MakeupFinish.luminous, MakeupFinish.natural],
    ),
    LocationAmbience(
      id: 'loc_studio',
      name: 'Fotoğraf / Stüdyo',
      lightingSummary: 'Flaş ışığı · Parlama yapmayan mat ve net dudak/far tonları',
      icon: Icons.camera_alt_outlined,
      intensityFactor: 0.95,
      preferredFinishes: [MakeupFinish.matte, MakeupFinish.satin],
    ),
    LocationAmbience(
      id: 'loc_wedding',
      name: 'Düğün / Nişan Salonu',
      lightingSummary: 'Avize & sıcak salon ışığı · Kalıcı saten ve ışıltılı şıklık',
      icon: Icons.celebration_outlined,
      intensityFactor: 1.02,
      preferredFinishes: [MakeupFinish.satin, MakeupFinish.luminous],
      isWarmDimLight: true,
      isDramaticEvening: true,
    ),
    LocationAmbience(
      id: 'loc_date',
      name: 'Romantik Buluşma',
      lightingSummary: 'Yumuşak akşam ışığı · Çekici gül/vişne tonları ve yumuşak far',
      icon: Icons.favorite_border_rounded,
      intensityFactor: 0.90,
      preferredFinishes: [MakeupFinish.satin, MakeupFinish.luminous],
      isWarmDimLight: true,
    ),
    LocationAmbience(
      id: 'loc_concert',
      name: 'Konser / Festival',
      lightingSummary: 'Renkli sahne ışıkları · Cesur, canlı ve yüksek pigmentli stil',
      icon: Icons.music_note_rounded,
      intensityFactor: 1.10,
      preferredFinishes: [MakeupFinish.luminous, MakeupFinish.matte],
      isDramaticEvening: true,
    ),
    LocationAmbience(
      id: 'loc_sport',
      name: 'Günlük Yürüyüş / Spor',
      lightingSummary: 'Doğal açık hava · Nefes alan çok hafif ve taze dokunuş',
      icon: Icons.directions_walk_rounded,
      intensityFactor: 0.62,
      preferredFinishes: [MakeupFinish.natural],
    ),
  ];
}
