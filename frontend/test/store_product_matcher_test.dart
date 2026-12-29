import 'package:ar_makyaj_sistemi/models/makeup_category.dart';
import 'package:ar_makyaj_sistemi/models/makeup_palette.dart';
import 'package:ar_makyaj_sistemi/models/makeup_state.dart';
import 'package:ar_makyaj_sistemi/services/store_product_matcher.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('StoreProductMatcher', () {
    test('colorToHex ve colorToRgbText doğru RGB/HEX çıktısı üretir', () {
      const color = Color(0xFFA91B2B);
      expect(StoreProductMatcher.colorToHex(color), '#A91B2B');
      expect(StoreProductMatcher.colorToRgbText(color), 'RGB(169, 27, 43)');
    });

    test('findTopMatches CIEDE2000 mesafesine göre sıralı Top 3 ürün döndürür',
        () {
      final redMatches = StoreProductMatcher.findTopMatches(
        category: MakeupCategory.lip,
        targetColor: const Color(0xFFA81D2C),
        limit: 3,
      );

      expect(redMatches.length, 3);
      expect(redMatches.first.product.brand, 'MAC');
      expect(redMatches.first.product.shadeName, 'Ruby Woo');
      expect(redMatches.first.matchPercent, greaterThanOrEqualTo(95));
      expect(redMatches[0].deltaE00, lessThanOrEqualTo(redMatches[1].deltaE00));
      expect(redMatches[1].deltaE00, lessThanOrEqualTo(redMatches[2].deltaE00));
      expect(redMatches.first.product.ecommerceUrl, contains('sephora.com.tr'));

      final nudeMatches = StoreProductMatcher.findTopMatches(
        category: MakeupCategory.lip,
        targetColor: const Color(0xFFA66858),
        limit: 3,
      );
      expect(nudeMatches.first.product.brand, 'MAC');
      expect(nudeMatches.first.product.shadeName, 'Velvet Teddy');
    });

    test('matchActiveMakeupState aktif tüm katmanlar için #1 mağaza ürünü bulur',
        () {
      final state = const MakeupState().applyPreset(MakeupCatalog.presets[2]);
      final matches = StoreProductMatcher.matchActiveMakeupState(state);

      expect(matches.length, greaterThanOrEqualTo(4));
      final categories = matches.map((m) => m.product.category).toSet();
      expect(categories, contains(MakeupCategory.lip));
      expect(categories, contains(MakeupCategory.blush));
      expect(categories, contains(MakeupCategory.eyeshadow));
      for (final match in matches) {
        expect(match.product.priceTl, greaterThan(0));
        expect(match.product.ecommerceUrl, startsWith('https://'));
      }
    });

    test('genişletilmiş mağaza kataloğunda 40+ marka ve 105+ ürün bulunur', () {
      expect(StoreProductMatcher.availableBrands.length, greaterThanOrEqualTo(40));
      expect(StoreProductMatcher.storeCatalog.length, greaterThanOrEqualTo(105));
      expect(
        StoreProductMatcher.availableBrands,
        containsAll(<String>[
          'Dior',
          'YSL Beauty',
          'Chanel',
          'Fenty Beauty',
          'Huda Beauty',
          'Kiko Milano',
          'Note Cosmétique',
          'Rhode',
          'Anastasia Beverly Hills',
          'Tarte',
        ]),
      );
    });

    test('findDupeComparison Lüks vs Uygun Fiyatlı muadili ve tasarrufu hesaplar',
        () {
      for (final category in const [
        MakeupCategory.lip,
        MakeupCategory.lipLiner,
        MakeupCategory.blush,
        MakeupCategory.contour,
        MakeupCategory.eyeshadow,
        MakeupCategory.foundation,
        MakeupCategory.concealer,
        MakeupCategory.eyebrow,
      ]) {
        final dupe = StoreProductMatcher.findDupeComparison(
          category: category,
          targetColor: const Color(0xFFB35D68),
        );
        expect(dupe, isNotNull);
        expect(dupe!.luxuryMatch.product.priceTl, greaterThanOrEqualTo(1100));
        expect(dupe.budgetDupe.product.priceTl, lessThanOrEqualTo(600));
        expect(dupe.savingsTl, greaterThan(400));
        expect(dupe.savingsPercent, greaterThanOrEqualTo(40));
        expect(dupe.pairSimilarityPercent, greaterThanOrEqualTo(76));
      }
    });

    test('PriceTier bütçe filtresi ürünleri fiyat aralığına göre doğru süzer',
        () {
      final budgetLip = StoreProductMatcher.findTopMatches(
        category: MakeupCategory.lip,
        targetColor: const Color(0xFFB35D68),
        limit: 5,
        priceTier: PriceTier.budget,
      );
      expect(budgetLip, isNotEmpty);
      for (final m in budgetLip) {
        expect(m.product.priceTl, lessThanOrEqualTo(550));
      }

      final luxuryLip = StoreProductMatcher.findTopMatches(
        category: MakeupCategory.lip,
        targetColor: const Color(0xFFB35D68),
        limit: 5,
        priceTier: PriceTier.luxury,
      );
      expect(luxuryLip, isNotEmpty);
      for (final m in luxuryLip) {
        expect(m.product.priceTl, greaterThan(1350));
      }
    });
  });
}
