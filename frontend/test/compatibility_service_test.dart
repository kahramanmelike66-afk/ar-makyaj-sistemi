import 'package:ar_makyaj_sistemi/models/makeup_category.dart';
import 'package:ar_makyaj_sistemi/models/makeup_palette.dart';
import 'package:ar_makyaj_sistemi/models/shopping_list_item.dart';
import 'package:ar_makyaj_sistemi/models/style_context.dart';
import 'package:ar_makyaj_sistemi/services/makeup_compatibility_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MakeupCompatibilityService', () {
    test('seçili ruj için cilt alt tonuna göre uyum yüzdesi hesaplar', () {
      final result = MakeupCompatibilityService.evaluateShade(
        category: MakeupCategory.lip,
        option: MakeupCatalog.lipColors[0], // Gül Kurusu
        skinToneLabel: 'Açık Ten · Soğuk Alt Ton',
      );
      expect(result.score, inInclusiveRange(50, 99));
      expect(result.badgeText, isNotEmpty);
      expect(result.explanation, contains('Soğuk'));
    });

    test('kombin rengi ve lokasyon ambiyansı için 3lü makyaj planı üretir', () {
      final plan = MakeupCompatibilityService.recommendForContext(
        skinToneLabel: 'Buğday Ten · Sıcak Alt Ton',
        outfit: StyleContextCatalog.outfitColors[5], // Zümrüt / Haki
        location: StyleContextCatalog.locations[2], // Akşam Yemeği / Restoran
      );

      expect(plan.overallScore, inInclusiveRange(70, 99));
      expect(plan.skinHarmonyScore, greaterThan(60));
      expect(plan.outfitHarmonyScore, greaterThan(60));
      expect(plan.locationHarmonyScore, greaterThan(60));
      expect(plan.recommendedState.lipColor, plan.lip.color);
      expect(plan.recommendedState.foundationColor, plan.foundation.color);
      expect(plan.stylistNote, contains('Akşam Yemeği'));
    });
  });

  group('ShoppingListController', () {
    test('ürün ekleme, çıkarma ve temizleme doğru çalışır', () {
      final ctrl = ShoppingListController();
      final item = ShoppingListItem(
        category: MakeupCategory.lip,
        option: MakeupCatalog.lipColors.first,
        compatibilityScore: 92,
        compatibilityNote: 'Test notu',
      );

      expect(ctrl.count, 0);
      expect(ctrl.toggle(item), isTrue);
      expect(ctrl.count, 1);
      expect(ctrl.contains(MakeupCategory.lip, item.option.id), isTrue);

      // Tekrar toggle edildiğinde çıkarır
      expect(ctrl.toggle(item), isFalse);
      expect(ctrl.count, 0);

      ctrl.addIfAbsent(item);
      ctrl.addIfAbsent(item);
      expect(ctrl.count, 1);
      ctrl.clear();
      expect(ctrl.count, 0);
    });
  });
}
