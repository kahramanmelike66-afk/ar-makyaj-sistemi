import 'package:ar_makyaj_sistemi/models/style_context.dart';
import 'package:ar_makyaj_sistemi/services/makeup_compatibility_service.dart';
import 'package:ar_makyaj_sistemi/services/outfit_color_detector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('OutfitColorDetector (Canlı Kıyafet Rengi Algılama)', () {
    test('CIEDE2000 ile koyu, açık ve renkli kıyafetleri doğru sınıflandırır', () {
      expect(
        OutfitColorDetector.matchColor(const Color(0xFF1F1E22)).matchedOption.id,
        'out_black',
      );
      expect(
        OutfitColorDetector.matchColor(const Color(0xFFF0EDE6)).matchedOption.id,
        'out_white',
      );
      expect(
        OutfitColorDetector.matchColor(const Color(0xFF9E1E2B)).matchedOption.id,
        'out_red',
      );
      expect(
        OutfitColorDetector.matchColor(const Color(0xFF1C3561)).matchedOption.id,
        'out_navy',
      );
      expect(
        OutfitColorDetector.matchColor(const Color(0xFF215B44)).matchedOption.id,
        'out_emerald',
      );
    });

    test('Akıllı öneri motoru Gece Daveti için Ofis ortamından daha yüksek yoğunluk ayarlar',
        () {
      final detected = OutfitColorDetector.matchColor(const Color(0xFF1C3561));
      final office = StyleContextCatalog.locations
          .firstWhere((l) => l.id == 'loc_office');
      final party = StyleContextCatalog.locations
          .firstWhere((l) => l.id == 'loc_party');

      final officePlan = MakeupCompatibilityService.recommendForContext(
        skinToneLabel: 'Buğday Ten · Sıcak Alt Ton',
        outfit: detected.matchedOption,
        location: office,
      );
      final partyPlan = MakeupCompatibilityService.recommendForContext(
        skinToneLabel: 'Buğday Ten · Sıcak Alt Ton',
        outfit: detected.matchedOption,
        location: party,
      );

      expect(
        partyPlan.recommendedState.lipIntensity,
        greaterThan(officePlan.recommendedState.lipIntensity),
      );
      expect(
        partyPlan.recommendedState.eyeshadowIntensity,
        greaterThan(officePlan.recommendedState.eyeshadowIntensity),
      );
    });
  });
}
