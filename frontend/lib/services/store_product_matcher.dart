import 'package:material_ui/material_ui.dart';
import '../models/makeup_category.dart';
import '../models/makeup_palette.dart';
import '../models/makeup_state.dart';
import 'color_calibration_service.dart';

/// Gerçek e-ticaret kozmetik mağazasındaki tek bir ürün tonu.
class StoreProduct {
  final String id;
  final MakeupCategory category;
  final String brand;
  final String productName;
  final String shadeName;
  final String storeName;
  final int priceTl;
  final Color color;
  final MakeupFinish finish;

  const StoreProduct({
    required this.id,
    required this.category,
    required this.brand,
    required this.productName,
    required this.shadeName,
    required this.storeName,
    required this.priceTl,
    required this.color,
    this.finish = MakeupFinish.satin,
  });

  /// Renk kodunun standart #RRGGBB HEX gösterimi.
  String get hexCode => StoreProductMatcher.colorToHex(color);

  /// Renk kodunun RGB(R, G, B) gösterimi.
  String get rgbText => StoreProductMatcher.colorToRgbText(color);

  /// İlgili mağazanın gerçek e-ticaret arama bağlantısı.
  String get ecommerceUrl {
    final q = Uri.encodeComponent('$brand $productName $shadeName');
    switch (storeName) {
      case 'Sephora':
        return 'https://www.sephora.com.tr/search?q=$q';
      case 'Watsons':
        return 'https://www.watsons.com.tr/search?text=$q';
      case 'Gratis':
        return 'https://www.gratis.com/search?q=$q';
      case 'Boyner':
        return 'https://www.boyner.com.tr/search?q=$q';
      case 'Beymen':
        return 'https://www.beymen.com/tr/search?q=$q';
      case 'Rossmann':
        return 'https://www.rossmann.com.tr/arama?q=$q';
      default:
        return 'https://www.trendyol.com/sr?q=$q';
    }
  }
}

/// Mağaza ürünlerini fiyat segmentine göre filtrelemek için bütçe seviyeleri.
enum PriceTier {
  all,
  budget,
  mid,
  luxury;

  String get label {
    switch (this) {
      case PriceTier.all:
        return 'Tümü';
      case PriceTier.budget:
        return 'Ekonomik ≤₺550';
      case PriceTier.mid:
        return 'Orta ₺551-1.350';
      case PriceTier.luxury:
        return 'Lüks ₺1.350+';
    }
  }

  String get shortLabel {
    switch (this) {
      case PriceTier.all:
        return 'Tümü';
      case PriceTier.budget:
        return 'Ekonomik';
      case PriceTier.mid:
        return 'Orta';
      case PriceTier.luxury:
        return 'Lüks';
    }
  }

  bool matches(int priceTl) {
    switch (this) {
      case PriceTier.all:
        return true;
      case PriceTier.budget:
        return priceTl <= 550;
      case PriceTier.mid:
        return priceTl > 550 && priceTl <= 1350;
      case PriceTier.luxury:
        return priceTl > 1350;
    }
  }
}

/// AR kamerada denenen bir rengin gerçek mağaza ürünüyle **CIEDE2000 (ΔE00)**
/// renk eşleşme sonucu.
class StoreProductMatch {
  final StoreProduct product;
  final Color queriedColor;
  final double deltaE00;
  final int matchPercent;

  const StoreProductMatch({
    required this.product,
    required this.queriedColor,
    required this.deltaE00,
    required this.matchPercent,
  });
}

/// Seçilen AR tonunun en yakın **Lüks (Prestij)** ürünü ile en yakın
/// **Uygun Fiyatlı Muadil (Dupe)** ürününün yan yana karşılaştırması.
class DupeComparison {
  final StoreProductMatch luxuryMatch;
  final StoreProductMatch budgetDupe;
  final double pairDeltaE00;
  final int pairSimilarityPercent;

  const DupeComparison({
    required this.luxuryMatch,
    required this.budgetDupe,
    required this.pairDeltaE00,
    required this.pairSimilarityPercent,
  });

  /// Lüks ürün yerine muadil tercih edildiğinde sağlanan net tasarruf (₺).
  int get savingsTl =>
      (luxuryMatch.product.priceTl - budgetDupe.product.priceTl).clamp(0, 99999);

  /// Tasarruf yüzdesi (%).
  int get savingsPercent {
    final luxPrice = luxuryMatch.product.priceTl;
    if (luxPrice <= 0 || savingsTl <= 0) return 0;
    return ((savingsTl / luxPrice) * 100.0).round().clamp(1, 95);
  }
}

/// AR'da beğenilen ürünlerin **RGB / HEX** kodlarını CIE L*a*b* + **CIEDE2000**
/// renk mesafesiyle gerçek kozmetik mağazalarındaki (Sephora, Watsons, Gratis,
/// Trendyol Kozmetik, Boyner) ürünlerle eşleştiren e-ticaret motoru.
class StoreProductMatcher {
  const StoreProductMatcher._();

  static String colorToHex(Color c) {
    final r = (c.r * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final g = (c.g * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final b = (c.b * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    return '#${(r + g + b).toUpperCase()}';
  }

  static String colorToRgbText(Color c) {
    final r = (c.r * 255).round().clamp(0, 255);
    final g = (c.g * 255).round().clamp(0, 255);
    final b = (c.b * 255).round().clamp(0, 255);
    return 'RGB($r, $g, $b)';
  }

  /// Katalogda yer alan benzersiz gerçek kozmetik markaları.
  static Set<String> get availableBrands =>
      storeCatalog.map((p) => p.brand).toSet();

  /// Gerçek mağaza ürün kataloğu (6 kategori, 40+ marka, 90 ürün).
  static const List<StoreProduct> storeCatalog = [
    // --- RUJ ---
    StoreProduct(
      id: 'st_lip_1',
      category: MakeupCategory.lip,
      brand: 'Charlotte Tilbury',
      productName: 'Matte Revolution',
      shadeName: 'Pillow Talk Original',
      storeName: 'Sephora',
      priceTl: 1650,
      color: Color(0xFFB35D68),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_lip_2',
      category: MakeupCategory.lip,
      brand: 'MAC',
      productName: 'MACximal Silky Matte',
      shadeName: 'Ruby Woo',
      storeName: 'Sephora',
      priceTl: 1180,
      color: Color(0xFFA91B2B),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lip_3',
      category: MakeupCategory.lip,
      brand: 'MAC',
      productName: 'Matte Lipstick',
      shadeName: 'Chili',
      storeName: 'Boyner',
      priceTl: 1150,
      color: Color(0xFF9E4134),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lip_4',
      category: MakeupCategory.lip,
      brand: 'Maybelline',
      productName: 'SuperStay Matte Ink',
      shadeName: '50 Voyager',
      storeName: 'Watsons',
      priceTl: 465,
      color: Color(0xFF6B1E30),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lip_5',
      category: MakeupCategory.lip,
      brand: 'MAC',
      productName: 'MACximal Matte',
      shadeName: 'Velvet Teddy',
      storeName: 'Sephora',
      priceTl: 1180,
      color: Color(0xFFA86A5A),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_lip_6',
      category: MakeupCategory.lip,
      brand: 'Flormar',
      productName: 'Silk Matte Liquid',
      shadeName: '02 Fall Rose',
      storeName: 'Gratis',
      priceTl: 279,
      color: Color(0xFFC17B84),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_lip_7',
      category: MakeupCategory.lip,
      brand: 'Maybelline',
      productName: 'SuperStay Vinyl Ink',
      shadeName: '35 Cheeky Coral',
      storeName: 'Trendyol Kozmetik',
      priceTl: 499,
      color: Color(0xFFD05A4E),
      finish: MakeupFinish.luminous,
    ),
    StoreProduct(
      id: 'st_lip_8',
      category: MakeupCategory.lip,
      brand: 'NYX',
      productName: 'Soft Matte Lip Cream',
      shadeName: 'Copenhagen',
      storeName: 'Watsons',
      priceTl: 389,
      color: Color(0xFF7B2443),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lip_9',
      category: MakeupCategory.lip,
      brand: 'Golden Rose',
      productName: 'Velvet Matte Lipstick',
      shadeName: '16 Mocha Brown',
      storeName: 'Gratis',
      priceTl: 229,
      color: Color(0xFF7E4D40),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lip_10',
      category: MakeupCategory.lip,
      brand: 'Dior',
      productName: 'Rouge Dior Velvet',
      shadeName: '999 Iconic Red',
      storeName: 'Beymen',
      priceTl: 2250,
      color: Color(0xFFB81E2E),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_lip_11',
      category: MakeupCategory.lip,
      brand: 'YSL Beauty',
      productName: 'Rouge Pur Couture The Slim',
      shadeName: '21 Rouge Paradoxe',
      storeName: 'Sephora',
      priceTl: 2150,
      color: Color(0xFF9C1628),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lip_12',
      category: MakeupCategory.lip,
      brand: 'Chanel',
      productName: 'Rouge Allure Velvet',
      shadeName: '62 Libre Nude',
      storeName: 'Beymen',
      priceTl: 2390,
      color: Color(0xFFB57869),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_lip_13',
      category: MakeupCategory.lip,
      brand: 'Fenty Beauty',
      productName: 'Stunna Lip Paint',
      shadeName: 'Uncensored Red',
      storeName: 'Sephora',
      priceTl: 1490,
      color: Color(0xFFB21826),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lip_14',
      category: MakeupCategory.lip,
      brand: 'Huda Beauty',
      productName: 'Power Bullet Matte',
      shadeName: 'Interview Dusty Peach',
      storeName: 'Sephora',
      priceTl: 1320,
      color: Color(0xFFC57D6D),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lip_15',
      category: MakeupCategory.lip,
      brand: 'Lancôme',
      productName: 'L\'Absolu Rouge Drama Matte',
      shadeName: '274 French Tea',
      storeName: 'Boyner',
      priceTl: 1980,
      color: Color(0xFFAE6861),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lip_16',
      category: MakeupCategory.lip,
      brand: 'Giorgio Armani',
      productName: 'Lip Maestro Velvet',
      shadeName: '206 Cedar Terracotta',
      storeName: 'Beymen',
      priceTl: 2190,
      color: Color(0xFF953A30),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_lip_17',
      category: MakeupCategory.lip,
      brand: 'Clinique',
      productName: 'Almost Lipstick',
      shadeName: 'Black Honey',
      storeName: 'Boyner',
      priceTl: 1290,
      color: Color(0xFF6E2A3A),
      finish: MakeupFinish.luminous,
    ),
    StoreProduct(
      id: 'st_lip_18',
      category: MakeupCategory.lip,
      brand: 'Kiko Milano',
      productName: 'Unlimited Double Touch',
      shadeName: '103 Natural Rose',
      storeName: 'Trendyol Kozmetik',
      priceTl: 579,
      color: Color(0xFFBA737B),
      finish: MakeupFinish.luminous,
    ),
    StoreProduct(
      id: 'st_lip_19',
      category: MakeupCategory.lip,
      brand: 'Note Cosmétique',
      productName: 'Mattemoist Lipgloss',
      shadeName: '403 Sugar Kiss',
      storeName: 'Gratis',
      priceTl: 289,
      color: Color(0xFFC9838B),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lip_20',
      category: MakeupCategory.lip,
      brand: 'Kylie Cosmetics',
      productName: 'Matte Lip Kit',
      shadeName: 'Dolce K Warm Beige',
      storeName: 'Sephora',
      priceTl: 1590,
      color: Color(0xFF966357),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lip_21',
      category: MakeupCategory.lip,
      brand: 'Bobbi Brown',
      productName: 'Crushed Lip Color',
      shadeName: 'Babe Pink Rose',
      storeName: 'Boyner',
      priceTl: 1690,
      color: Color(0xFFC85D72),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_lip_22',
      category: MakeupCategory.lip,
      brand: 'Revlon',
      productName: 'Super Lustrous Lipstick',
      shadeName: '535 Rum Raisin',
      storeName: 'Watsons',
      priceTl: 399,
      color: Color(0xFF8B4346),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_lip_23',
      category: MakeupCategory.lip,
      brand: 'Beaulis',
      productName: 'Kiss It Matte Liquid',
      shadeName: '115 Berry Crush',
      storeName: 'Gratis',
      priceTl: 149,
      color: Color(0xFF8A2B4C),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lip_24',
      category: MakeupCategory.lip,
      brand: 'Farmasi',
      productName: 'Matte Liquid Lipstick',
      shadeName: '203 Nude Essence',
      storeName: 'Trendyol Kozmetik',
      priceTl: 259,
      color: Color(0xFFB97D6E),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lip_25',
      category: MakeupCategory.lip,
      brand: 'Rhode',
      productName: 'Peptide Lip Tint',
      shadeName: 'Espresso Rich Brown',
      storeName: 'Trendyol Kozmetik',
      priceTl: 1290,
      color: Color(0xFF6B4239),
      finish: MakeupFinish.luminous,
    ),

    // --- ALLIK ---
    StoreProduct(
      id: 'st_bls_1',
      category: MakeupCategory.blush,
      brand: 'NARS',
      productName: 'Blush',
      shadeName: 'Orgasm Peach',
      storeName: 'Sephora',
      priceTl: 1590,
      color: Color(0xFFE18C76),
      finish: MakeupFinish.luminous,
    ),
    StoreProduct(
      id: 'st_bls_2',
      category: MakeupCategory.blush,
      brand: 'Rare Beauty',
      productName: 'Soft Pinch Liquid Blush',
      shadeName: 'Hope Dusty Rose',
      storeName: 'Sephora',
      priceTl: 1350,
      color: Color(0xFFDC8296),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_bls_3',
      category: MakeupCategory.blush,
      brand: 'Pastel',
      productName: 'Profashion Cream Blush',
      shadeName: '42 Rose Petal',
      storeName: 'Gratis',
      priceTl: 199,
      color: Color(0xFFC66A7D),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_bls_4',
      category: MakeupCategory.blush,
      brand: 'Benefit',
      productName: 'WANDERful World',
      shadeName: 'Shellie Terracotta',
      storeName: 'Sephora',
      priceTl: 1490,
      color: Color(0xFFB56651),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_bls_5',
      category: MakeupCategory.blush,
      brand: 'Maybelline',
      productName: 'Cheek Heat Gel',
      shadeName: '20 Rose Berry',
      storeName: 'Watsons',
      priceTl: 349,
      color: Color(0xFFA84D67),
      finish: MakeupFinish.natural,
    ),
    StoreProduct(
      id: 'st_bls_6',
      category: MakeupCategory.blush,
      brand: 'Flormar',
      productName: 'Baked Blush-On',
      shadeName: '044 Sun Bronze',
      storeName: 'Trendyol Kozmetik',
      priceTl: 295,
      color: Color(0xFFC47A57),
      finish: MakeupFinish.luminous,
    ),
    StoreProduct(
      id: 'st_bls_7',
      category: MakeupCategory.blush,
      brand: 'Dior',
      productName: 'Backstage Rosy Glow',
      shadeName: '001 Cool Pink',
      storeName: 'Sephora',
      priceTl: 2150,
      color: Color(0xFFE58EA8),
      finish: MakeupFinish.natural,
    ),
    StoreProduct(
      id: 'st_bls_8',
      category: MakeupCategory.blush,
      brand: 'Rhode',
      productName: 'Pocket Blush',
      shadeName: 'Sleepy Girl Mauve',
      storeName: 'Trendyol Kozmetik',
      priceTl: 1450,
      color: Color(0xFFB46974),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_bls_9',
      category: MakeupCategory.blush,
      brand: 'Charlotte Tilbury',
      productName: 'Cheek to Chic',
      shadeName: 'Pillow Talk Rose',
      storeName: 'Sephora',
      priceTl: 1890,
      color: Color(0xFFD27C88),
      finish: MakeupFinish.luminous,
    ),
    StoreProduct(
      id: 'st_bls_10',
      category: MakeupCategory.blush,
      brand: 'Hourglass',
      productName: 'Ambient Lighting Blush',
      shadeName: 'Mood Exposure Plum',
      storeName: 'Sephora',
      priceTl: 2190,
      color: Color(0xFFAD6273),
      finish: MakeupFinish.luminous,
    ),
    StoreProduct(
      id: 'st_bls_11',
      category: MakeupCategory.blush,
      brand: 'Fenty Beauty',
      productName: 'Cheeks Out Freestyle',
      shadeName: 'Petal Poppin Soft Pink',
      storeName: 'Sephora',
      priceTl: 1390,
      color: Color(0xFFDF8597),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_bls_12',
      category: MakeupCategory.blush,
      brand: 'Kiko Milano',
      productName: 'Unlimited Blush',
      shadeName: '06 Heavy Coral',
      storeName: 'Trendyol Kozmetik',
      priceTl: 529,
      color: Color(0xFFD87266),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_bls_13',
      category: MakeupCategory.blush,
      brand: 'Note Cosmétique',
      productName: 'Luminous Silk Compact',
      shadeName: '05 Desert Rose',
      storeName: 'Gratis',
      priceTl: 269,
      color: Color(0xFFC27279),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_bls_14',
      category: MakeupCategory.blush,
      brand: 'Physicians Formula',
      productName: 'Murumuru Butter Blush',
      shadeName: 'Vintage Rouge',
      storeName: 'Watsons',
      priceTl: 549,
      color: Color(0xFFCC7C73),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_bls_15',
      category: MakeupCategory.blush,
      brand: 'Essence',
      productName: 'Baby Got Blush Stick',
      shadeName: '10 Tickle Me Pink',
      storeName: 'Rossmann',
      priceTl: 179,
      color: Color(0xFFDA7A92),
      finish: MakeupFinish.natural,
    ),

    // --- GÖZ FARI ---
    StoreProduct(
      id: 'st_eye_1',
      category: MakeupCategory.eyeshadow,
      brand: 'Urban Decay',
      productName: 'Naked Reloaded',
      shadeName: 'Bribe Champagne',
      storeName: 'Sephora',
      priceTl: 1850,
      color: Color(0xFFCEA88C),
      finish: MakeupFinish.luminous,
    ),
    StoreProduct(
      id: 'st_eye_2',
      category: MakeupCategory.eyeshadow,
      brand: 'MAC',
      productName: 'Eye Shadow',
      shadeName: 'Satin Taupe / Bronze',
      storeName: 'Boyner',
      priceTl: 890,
      color: Color(0xFF8A593D),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_eye_3',
      category: MakeupCategory.eyeshadow,
      brand: 'Maybelline',
      productName: 'Color Tattoo 24H',
      shadeName: '35 On & On Rose Gold',
      storeName: 'Watsons',
      priceTl: 329,
      color: Color(0xFFB77B7F),
      finish: MakeupFinish.luminous,
    ),
    StoreProduct(
      id: 'st_eye_4',
      category: MakeupCategory.eyeshadow,
      brand: 'NYX',
      productName: 'Ultimate Shadow',
      shadeName: 'Smoky Charcoal',
      storeName: 'Trendyol Kozmetik',
      priceTl: 589,
      color: Color(0xFF514F59),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_eye_5',
      category: MakeupCategory.eyeshadow,
      brand: 'Flormar',
      productName: 'Mono Eyeshadow',
      shadeName: '018 Plum Velvet',
      storeName: 'Gratis',
      priceTl: 189,
      color: Color(0xFF6A3F5C),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_eye_6',
      category: MakeupCategory.eyeshadow,
      brand: 'L\'Oréal Paris',
      productName: 'Color Queen Oil',
      shadeName: '26 Emerald / Olive',
      storeName: 'Watsons',
      priceTl: 359,
      color: Color(0xFF3E614E),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_eye_7',
      category: MakeupCategory.eyeshadow,
      brand: 'Huda Beauty',
      productName: 'Nude Obsessions',
      shadeName: 'Medium Terracotta',
      storeName: 'Sephora',
      priceTl: 1690,
      color: Color(0xFFA76652),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_eye_8',
      category: MakeupCategory.eyeshadow,
      brand: 'Anastasia Beverly Hills',
      productName: 'Soft Glam Palette',
      shadeName: 'Sultry Warm Bronze',
      storeName: 'Sephora',
      priceTl: 2290,
      color: Color(0xFF976951),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_eye_9',
      category: MakeupCategory.eyeshadow,
      brand: 'Too Faced',
      productName: 'Born This Way The Natural Nudes',
      shadeName: 'Cocoa Truffle',
      storeName: 'Sephora',
      priceTl: 2150,
      color: Color(0xFF6B483A),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_eye_10',
      category: MakeupCategory.eyeshadow,
      brand: 'Chanel',
      productName: 'Les 4 Ombres',
      shadeName: '308 Clair-Obscur Taupe',
      storeName: 'Beymen',
      priceTl: 2950,
      color: Color(0xFF83716A),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_eye_11',
      category: MakeupCategory.eyeshadow,
      brand: 'Revolution',
      productName: 'Reloaded Velvet Rose',
      shadeName: 'Warm Gold Copper',
      storeName: 'Watsons',
      priceTl: 349,
      color: Color(0xFFB98456),
      finish: MakeupFinish.luminous,
    ),
    StoreProduct(
      id: 'st_eye_12',
      category: MakeupCategory.eyeshadow,
      brand: 'Wet n Wild',
      productName: 'Color Icon 5-Pan',
      shadeName: 'Walking on Eggshells',
      storeName: 'Gratis',
      priceTl: 219,
      color: Color(0xFFC39C89),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_eye_13',
      category: MakeupCategory.eyeshadow,
      brand: 'Kiko Milano',
      productName: 'Long Lasting Eyeshadow Stick',
      shadeName: '05 Rosy Brown',
      storeName: 'Trendyol Kozmetik',
      priceTl: 469,
      color: Color(0xFF8B635D),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_eye_14',
      category: MakeupCategory.eyeshadow,
      brand: 'Laura Mercier',
      productName: 'Caviar Stick Eye Color',
      shadeName: 'Amethyst Mauve',
      storeName: 'Beymen',
      priceTl: 1490,
      color: Color(0xFF77586A),
      finish: MakeupFinish.satin,
    ),

    // --- FONDÖTEN ---
    StoreProduct(
      id: 'st_fnd_1',
      category: MakeupCategory.foundation,
      brand: 'Estée Lauder',
      productName: 'Double Wear',
      shadeName: '1C1 Cool Bone',
      storeName: 'Boyner',
      priceTl: 2350,
      color: Color(0xFFF1DACB),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_fnd_2',
      category: MakeupCategory.foundation,
      brand: 'L\'Oréal Paris',
      productName: 'True Match',
      shadeName: '2N Vanilla',
      storeName: 'Watsons',
      priceTl: 649,
      color: Color(0xFFE7C7AD),
      finish: MakeupFinish.natural,
    ),
    StoreProduct(
      id: 'st_fnd_3',
      category: MakeupCategory.foundation,
      brand: 'Maybelline',
      productName: 'Fit Me Matte+Poreless',
      shadeName: '128 Warm Nude',
      storeName: 'Gratis',
      priceTl: 449,
      color: Color(0xFFD9B294),
      finish: MakeupFinish.natural,
    ),
    StoreProduct(
      id: 'st_fnd_4',
      category: MakeupCategory.foundation,
      brand: 'MAC',
      productName: 'Studio Fix Fluid',
      shadeName: 'NC30 Warm Sand',
      storeName: 'Sephora',
      priceTl: 1790,
      color: Color(0xFFCCA07E),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_fnd_5',
      category: MakeupCategory.foundation,
      brand: 'NARS',
      productName: 'Light Reflecting',
      shadeName: 'Stromboli Olive',
      storeName: 'Sephora',
      priceTl: 2150,
      color: Color(0xFFBD9674),
      finish: MakeupFinish.luminous,
    ),
    StoreProduct(
      id: 'st_fnd_6',
      category: MakeupCategory.foundation,
      brand: 'Estée Lauder',
      productName: 'Double Wear',
      shadeName: '5W1 Bronze Caramel',
      storeName: 'Trendyol Kozmetik',
      priceTl: 2350,
      color: Color(0xFF8C5B3E),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_fnd_7',
      category: MakeupCategory.foundation,
      brand: 'Giorgio Armani',
      productName: 'Luminous Silk Foundation',
      shadeName: '4.5 Natural Beige',
      storeName: 'Beymen',
      priceTl: 2890,
      color: Color(0xFFDFB99B),
      finish: MakeupFinish.luminous,
    ),
    StoreProduct(
      id: 'st_fnd_8',
      category: MakeupCategory.foundation,
      brand: 'Dior',
      productName: 'Forever Skin Glow',
      shadeName: '2N Neutral',
      storeName: 'Sephora',
      priceTl: 2650,
      color: Color(0xFFE3C0A5),
      finish: MakeupFinish.luminous,
    ),
    StoreProduct(
      id: 'st_fnd_9',
      category: MakeupCategory.foundation,
      brand: 'Lancôme',
      productName: 'Teint Idole Ultra Wear',
      shadeName: '210C Buff Cool',
      storeName: 'Boyner',
      priceTl: 2450,
      color: Color(0xFFEBCBB7),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_fnd_10',
      category: MakeupCategory.foundation,
      brand: 'Fenty Beauty',
      productName: 'Pro Filt\'r Soft Matte',
      shadeName: '240 Warm Olive',
      storeName: 'Sephora',
      priceTl: 1950,
      color: Color(0xFFC59B78),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_fnd_11',
      category: MakeupCategory.foundation,
      brand: 'Shiseido',
      productName: 'Synchro Skin Radiant Lifting',
      shadeName: '220 Linen',
      storeName: 'Boyner',
      priceTl: 2590,
      color: Color(0xFFE6C5AB),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_fnd_12',
      category: MakeupCategory.foundation,
      brand: 'Make Up For Ever',
      productName: 'HD Skin Foundation',
      shadeName: '1N14 Neutral Light',
      storeName: 'Sephora',
      priceTl: 2090,
      color: Color(0xFFEBD0BA),
      finish: MakeupFinish.natural,
    ),
    StoreProduct(
      id: 'st_fnd_13',
      category: MakeupCategory.foundation,
      brand: 'Missha',
      productName: 'M Perfect Cover BB Cream',
      shadeName: 'No.23 Natural Beige',
      storeName: 'Trendyol Kozmetik',
      priceTl: 589,
      color: Color(0xFFD6B39A),
      finish: MakeupFinish.natural,
    ),
    StoreProduct(
      id: 'st_fnd_14',
      category: MakeupCategory.foundation,
      brand: 'Max Factor',
      productName: 'Facefinity All Day Flawless',
      shadeName: '55 Beige',
      storeName: 'Watsons',
      priceTl: 529,
      color: Color(0xFFD1A888),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_fnd_15',
      category: MakeupCategory.foundation,
      brand: 'Catrice',
      productName: 'HD Liquid Coverage',
      shadeName: '030 Sand Beige',
      storeName: 'Rossmann',
      priceTl: 349,
      color: Color(0xFFD5AF8F),
      finish: MakeupFinish.matte,
    ),

    // --- KAPATICI ---
    StoreProduct(
      id: 'st_cnc_1',
      category: MakeupCategory.concealer,
      brand: 'NARS',
      productName: 'Radiant Creamy',
      shadeName: 'Chantilly Porcelain',
      storeName: 'Sephora',
      priceTl: 1450,
      color: Color(0xFFF9EEE4),
      finish: MakeupFinish.luminous,
    ),
    StoreProduct(
      id: 'st_cnc_2',
      category: MakeupCategory.concealer,
      brand: 'Maybelline',
      productName: 'Instant Anti-Age Eraser',
      shadeName: '01 Light Ivory',
      storeName: 'Watsons',
      priceTl: 439,
      color: Color(0xFFF2DFCE),
      finish: MakeupFinish.natural,
    ),
    StoreProduct(
      id: 'st_cnc_3',
      category: MakeupCategory.concealer,
      brand: 'L\'Oréal Paris',
      productName: 'Infaillible More Than',
      shadeName: '327 Cashmere Honey',
      storeName: 'Gratis',
      priceTl: 479,
      color: Color(0xFFE5C1A3),
      finish: MakeupFinish.natural,
    ),
    StoreProduct(
      id: 'st_cnc_4',
      category: MakeupCategory.concealer,
      brand: 'NYX',
      productName: 'Bare With Me Serum',
      shadeName: '04 Beige Olive',
      storeName: 'Trendyol Kozmetik',
      priceTl: 499,
      color: Color(0xFFCFA482),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_cnc_5',
      category: MakeupCategory.concealer,
      brand: 'MAC',
      productName: 'Studio Fix 24H',
      shadeName: 'NC42 Warm Caramel',
      storeName: 'Sephora',
      priceTl: 1290,
      color: Color(0xFFB07E5B),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_cnc_6',
      category: MakeupCategory.concealer,
      brand: 'Tarte',
      productName: 'Shape Tape Concealer',
      shadeName: '22N Light Neutral',
      storeName: 'Sephora',
      priceTl: 1550,
      color: Color(0xFFEED5C0),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_cnc_7',
      category: MakeupCategory.concealer,
      brand: 'Too Faced',
      productName: 'Born This Way Super Coverage',
      shadeName: 'Swan Fair Neutral',
      storeName: 'Sephora',
      priceTl: 1490,
      color: Color(0xFFF5E5D6),
      finish: MakeupFinish.natural,
    ),
    StoreProduct(
      id: 'st_cnc_8',
      category: MakeupCategory.concealer,
      brand: 'Givenchy',
      productName: 'Prisme Libre Skin-Caring',
      shadeName: 'N95 Light Beige',
      storeName: 'Beymen',
      priceTl: 1850,
      color: Color(0xFFEBD0BA),
      finish: MakeupFinish.luminous,
    ),
    StoreProduct(
      id: 'st_cnc_9',
      category: MakeupCategory.concealer,
      brand: 'Hourglass',
      productName: 'Vanish Airbrush Concealer',
      shadeName: 'Sepia Warm Medium',
      storeName: 'Sephora',
      priceTl: 1690,
      color: Color(0xFFD6AC8C),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_cnc_10',
      category: MakeupCategory.concealer,
      brand: 'Revolution',
      productName: 'Conceal & Define',
      shadeName: 'C4 Light Pink',
      storeName: 'Watsons',
      priceTl: 279,
      color: Color(0xFFF0D7C8),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_cnc_11',
      category: MakeupCategory.concealer,
      brand: 'Rimmel London',
      productName: 'Multi-Tasker Concealer',
      shadeName: '040 Ivory',
      storeName: 'Gratis',
      priceTl: 319,
      color: Color(0xFFEDD4BE),
      finish: MakeupFinish.natural,
    ),

    // --- KAŞ ---
    StoreProduct(
      id: 'st_brw_1',
      category: MakeupCategory.eyebrow,
      brand: 'Benefit',
      productName: 'Precisely, My Brow',
      shadeName: '02 Warm Golden',
      storeName: 'Sephora',
      priceTl: 1190,
      color: Color(0xFF8E7965),
      finish: MakeupFinish.natural,
    ),
    StoreProduct(
      id: 'st_brw_2',
      category: MakeupCategory.eyebrow,
      brand: 'NYX',
      productName: 'Micro Brow Pencil',
      shadeName: 'Ash Brown',
      storeName: 'Watsons',
      priceTl: 429,
      color: Color(0xFF6C5341),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_brw_3',
      category: MakeupCategory.eyebrow,
      brand: 'Flormar',
      productName: 'Eyebrow Pencil',
      shadeName: '403 Dark Brown',
      storeName: 'Gratis',
      priceTl: 169,
      color: Color(0xFF453127),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_brw_4',
      category: MakeupCategory.eyebrow,
      brand: 'Maybelline',
      productName: 'Brow Ultra Slim',
      shadeName: '06 Black Brown',
      storeName: 'Trendyol Kozmetik',
      priceTl: 349,
      color: Color(0xFF281E1B),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_brw_5',
      category: MakeupCategory.eyebrow,
      brand: 'Anastasia Beverly Hills',
      productName: 'Brow Wiz',
      shadeName: 'Medium Brown',
      storeName: 'Sephora',
      priceTl: 1190,
      color: Color(0xFF5D4638),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_brw_6',
      category: MakeupCategory.eyebrow,
      brand: 'Anastasia Beverly Hills',
      productName: 'Dipbrow Pomade',
      shadeName: 'Soft Brown',
      storeName: 'Sephora',
      priceTl: 1150,
      color: Color(0xFF7A614D),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_brw_7',
      category: MakeupCategory.eyebrow,
      brand: 'Golden Rose',
      productName: 'Longstay Precise Browliner',
      shadeName: '104 Cool Brown',
      storeName: 'Gratis',
      priceTl: 199,
      color: Color(0xFF564236),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_brw_8',
      category: MakeupCategory.eyebrow,
      brand: 'Essence',
      productName: 'Make Me Brow Gel Mascara',
      shadeName: '02 Browny Brows',
      storeName: 'Rossmann',
      priceTl: 159,
      color: Color(0xFF634D3E),
      finish: MakeupFinish.natural,
    ),
    StoreProduct(
      id: 'st_brw_9',
      category: MakeupCategory.eyebrow,
      brand: 'Catrice',
      productName: 'Slim\'Matic Ultra Precise',
      shadeName: '035 Ash Brown',
      storeName: 'Rossmann',
      priceTl: 189,
      color: Color(0xFF5E4A3E),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_brw_10',
      category: MakeupCategory.eyebrow,
      brand: 'Pastel',
      productName: 'Profashion Brow Pomade',
      shadeName: '04 Espresso',
      storeName: 'Gratis',
      priceTl: 229,
      color: Color(0xFF3A2922),
      finish: MakeupFinish.matte,
    ),

    // --- KONTÜR / BRONZER (5 Lüks + 5 Uygun Fiyatlı Muadil) ---
    StoreProduct(
      id: 'st_cnt_1',
      category: MakeupCategory.contour,
      brand: 'Benefit',
      productName: 'Hoola Matte Bronzer',
      shadeName: 'Original',
      storeName: 'Sephora',
      priceTl: 1690,
      color: Color(0xFFA0704E),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_cnt_2',
      category: MakeupCategory.contour,
      brand: 'Charlotte Tilbury',
      productName: 'Hollywood Contour Wand',
      shadeName: 'Fair-Medium',
      storeName: 'Beymen',
      priceTl: 2150,
      color: Color(0xFF8C6248),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_cnt_3',
      category: MakeupCategory.contour,
      brand: 'Fenty Beauty',
      productName: 'Match Stix Contour Skinstick',
      shadeName: 'Amber',
      storeName: 'Sephora',
      priceTl: 1580,
      color: Color(0xFF9C8373),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_cnt_4',
      category: MakeupCategory.contour,
      brand: 'Dior',
      productName: 'Forever Natural Bronze',
      shadeName: '03 Soft Bronze',
      storeName: 'Beymen',
      priceTl: 2450,
      color: Color(0xFFB68C68),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_cnt_5',
      category: MakeupCategory.contour,
      brand: 'NARS',
      productName: 'Laguna Bronzing Powder',
      shadeName: '02 Laguna',
      storeName: 'Sephora',
      priceTl: 1990,
      color: Color(0xFF8B583E),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_cnt_6',
      category: MakeupCategory.contour,
      brand: 'Flormar',
      productName: 'Terracotta Bronzing Powder',
      shadeName: '01 Golden',
      storeName: 'Gratis',
      priceTl: 349,
      color: Color(0xFFA27250),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_cnt_7',
      category: MakeupCategory.contour,
      brand: 'NYX',
      productName: 'Wonder Stick Dual-Ended',
      shadeName: 'Universal Light',
      storeName: 'Watsons',
      priceTl: 489,
      color: Color(0xFF8F654B),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_cnt_8',
      category: MakeupCategory.contour,
      brand: 'Physicians Formula',
      productName: 'Butter Bronzer',
      shadeName: 'Bronzer',
      storeName: 'Trendyol Kozmetik',
      priceTl: 529,
      color: Color(0xFFB38967),
      finish: MakeupFinish.satin,
    ),
    StoreProduct(
      id: 'st_cnt_9',
      category: MakeupCategory.contour,
      brand: 'Pastel',
      productName: 'Profashion Contour Kit',
      shadeName: 'Cool Taupe',
      storeName: 'Gratis',
      priceTl: 269,
      color: Color(0xFF9A8070),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_cnt_10',
      category: MakeupCategory.contour,
      brand: 'Essence',
      productName: 'Baby Got Bronze',
      shadeName: '10 Cinnamon',
      storeName: 'Rossmann',
      priceTl: 189,
      color: Color(0xFF87553C),
      finish: MakeupFinish.matte,
    ),

    // --- DUDAK KALEMİ (5 Lüks + 5 Uygun Fiyatlı Muadil) ---
    StoreProduct(
      id: 'st_lnr_1',
      category: MakeupCategory.lipLiner,
      brand: 'Charlotte Tilbury',
      productName: 'Lip Cheat',
      shadeName: 'Pillow Talk',
      storeName: 'Beymen',
      priceTl: 1380,
      color: Color(0xFFA96973),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lnr_2',
      category: MakeupCategory.lipLiner,
      brand: 'MAC',
      productName: 'Lip Pencil',
      shadeName: 'Whirl',
      storeName: 'Sephora',
      priceTl: 1120,
      color: Color(0xFF8E5446),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lnr_3',
      category: MakeupCategory.lipLiner,
      brand: 'MAC',
      productName: 'Lip Pencil',
      shadeName: 'Spice',
      storeName: 'Boyner',
      priceTl: 1120,
      color: Color(0xFF934855),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lnr_4',
      category: MakeupCategory.lipLiner,
      brand: 'Dior',
      productName: 'Dior Contour',
      shadeName: '999 Classic Red',
      storeName: 'Beymen',
      priceTl: 1690,
      color: Color(0xFF8E1624),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lnr_5',
      category: MakeupCategory.lipLiner,
      brand: 'Chanel',
      productName: 'Le Crayon Lèvres',
      shadeName: '174 Rouge Tendre',
      storeName: 'Boyner',
      priceTl: 1790,
      color: Color(0xFF561525),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lnr_6',
      category: MakeupCategory.lipLiner,
      brand: 'NYX',
      productName: 'Line Loud Lip Pencil',
      shadeName: '04 Magic Maker',
      storeName: 'Watsons',
      priceTl: 349,
      color: Color(0xFFA66670),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lnr_7',
      category: MakeupCategory.lipLiner,
      brand: 'Flormar',
      productName: 'Waterproof Lip Liner',
      shadeName: '201 Natural Nude',
      storeName: 'Gratis',
      priceTl: 169,
      color: Color(0xFF915749),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lnr_8',
      category: MakeupCategory.lipLiner,
      brand: 'Golden Rose',
      productName: 'Dream Lips Lipliner',
      shadeName: '504 Rose Dust',
      storeName: 'Trendyol Kozmetik',
      priceTl: 129,
      color: Color(0xFF904754),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lnr_9',
      category: MakeupCategory.lipLiner,
      brand: 'Essence',
      productName: '8h Matte Comfort Liner',
      shadeName: '09 Red Flag',
      storeName: 'Rossmann',
      priceTl: 119,
      color: Color(0xFF8C1826),
      finish: MakeupFinish.matte,
    ),
    StoreProduct(
      id: 'st_lnr_10',
      category: MakeupCategory.lipLiner,
      brand: 'Maybelline',
      productName: 'Lifter Liner',
      shadeName: '05 On It',
      storeName: 'Watsons',
      priceTl: 299,
      color: Color(0xFF5A342B),
      finish: MakeupFinish.matte,
    ),
  ];

  /// Verilen kategori ve RGB/HEX rengi için CIEDE2000 ile en yakın gerçek
  /// mağaza ürünlerini (isteğe bağlı bütçe filtresiyle) döndürür.
  static List<StoreProductMatch> findTopMatches({
    required MakeupCategory category,
    required Color targetColor,
    int limit = 3,
    PriceTier priceTier = PriceTier.all,
  }) {
    final targetLab = ColorCalibrationService.srgbToLab(targetColor);
    final candidates = storeCatalog.where(
      (p) => p.category == category && priceTier.matches(p.priceTl),
    );

    final matches = candidates.map((product) {
      final prodLab = ColorCalibrationService.srgbToLab(product.color);
      final dE = ColorCalibrationService.deltaE2000(targetLab, prodLab);
      final pct = (100.0 - dE * 1.9).round().clamp(62, 99);
      return StoreProductMatch(
        product: product,
        queriedColor: targetColor,
        deltaE00: dE,
        matchPercent: pct,
      );
    }).toList()
      ..sort((a, b) => a.deltaE00.compareTo(b.deltaE00));

    return matches.take(limit).toList(growable: false);
  }

  /// Seçilen AR tonu için en yakın **Lüks (₺1.100+)** ürün ile en yakın
  /// **Uygun Fiyatlı Muadil (≤₺600)** ürünü eşleştirir ve tasarruf oranını hesaplar.
  static DupeComparison? findDupeComparison({
    required MakeupCategory category,
    required Color targetColor,
  }) {
    final targetLab = ColorCalibrationService.srgbToLab(targetColor);
    final categoryItems =
        storeCatalog.where((p) => p.category == category).toList(growable: false);
    if (categoryItems.length < 2) return null;

    StoreProductMatch scoreProduct(StoreProduct product) {
      final prodLab = ColorCalibrationService.srgbToLab(product.color);
      final dE = ColorCalibrationService.deltaE2000(targetLab, prodLab);
      final pct = (100.0 - dE * 1.9).round().clamp(62, 99);
      return StoreProductMatch(
        product: product,
        queriedColor: targetColor,
        deltaE00: dE,
        matchPercent: pct,
      );
    }

    final luxuryCandidates = categoryItems
        .where((p) => p.priceTl >= 1100)
        .map(scoreProduct)
        .toList()
      ..sort((a, b) => a.deltaE00.compareTo(b.deltaE00));

    final budgetCandidates = categoryItems
        .where((p) => p.priceTl <= 600)
        .map(scoreProduct)
        .toList()
      ..sort((a, b) => a.deltaE00.compareTo(b.deltaE00));

    if (luxuryCandidates.isEmpty || budgetCandidates.isEmpty) return null;

    final lux = luxuryCandidates.first;
    // Lüks ürüne renkçe en yakın (ve hedef renge de yakın) uygun fiyatlı muadili seç
    final luxLab = ColorCalibrationService.srgbToLab(lux.product.color);
    budgetCandidates.sort((a, b) {
      final dALux = ColorCalibrationService.deltaE2000(
        luxLab,
        ColorCalibrationService.srgbToLab(a.product.color),
      );
      final dBLux = ColorCalibrationService.deltaE2000(
        luxLab,
        ColorCalibrationService.srgbToLab(b.product.color),
      );
      final scoreA = a.deltaE00 * 0.65 + dALux * 0.35;
      final scoreB = b.deltaE00 * 0.65 + dBLux * 0.35;
      return scoreA.compareTo(scoreB);
    });

    final dupe = budgetCandidates.first;
    final pairDE = ColorCalibrationService.deltaE2000(
      luxLab,
      ColorCalibrationService.srgbToLab(dupe.product.color),
    );
    final pairSimilarity = (100.0 - pairDE * 1.6).round().clamp(76, 99);

    return DupeComparison(
      luxuryMatch: lux,
      budgetDupe: dupe,
      pairDeltaE00: pairDE,
      pairSimilarityPercent: pairSimilarity,
    );
  }

  /// Yüzde şu an aktif olan tüm makyaj katmanlarının en yakın #1 mağaza
  /// eşleşmelerini (isteğe bağlı bütçe filtresiyle) tek seferde listeler.
  static List<StoreProductMatch> matchActiveMakeupState(
    MakeupState state, {
    PriceTier priceTier = PriceTier.all,
  }) {
    final activeLayers = <(MakeupCategory, Color?)>[
      (MakeupCategory.lip, state.effectiveLipIntensity > 0 ? state.lipColor : null),
      (MakeupCategory.lipLiner, state.effectiveLipLinerIntensity > 0 ? state.lipLinerColor : null),
      (MakeupCategory.blush, state.effectiveBlushIntensity > 0 ? state.blushColor : null),
      (MakeupCategory.contour, state.effectiveContourIntensity > 0 ? state.contourColor : null),
      (MakeupCategory.eyeshadow, state.effectiveEyeshadowIntensity > 0 ? state.eyeshadowColor : null),
      (MakeupCategory.foundation, state.effectiveFoundationIntensity > 0 ? state.foundationColor : null),
      (MakeupCategory.concealer, state.effectiveConcealerIntensity > 0 ? state.concealerColor : null),
      (MakeupCategory.eyebrow, state.effectiveEyebrowIntensity > 0 ? state.eyebrowColor : null),
    ];

    final results = <StoreProductMatch>[];
    for (final (cat, color) in activeLayers) {
      if (color == null) continue;
      final top = findTopMatches(
        category: cat,
        targetColor: color,
        limit: 1,
        priceTier: priceTier,
      );
      if (top.isNotEmpty) results.add(top.first);
    }
    return results;
  }
}
