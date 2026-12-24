import 'package:ar_makyaj_sistemi/models/seasonal_color_profile.dart';
import 'package:ar_makyaj_sistemi/services/color_calibration_service.dart';
import 'package:ar_makyaj_sistemi/services/skin_tone_analyzer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SeasonalColorAnalyzer (4 Mevsim Renk Tipi)', () {
    test('açık ve soğuk alt tonu Cool Summer · Soğuk Yaz olarak sınıflandırır', () {
      final result = SkinToneAnalyzer.classifyRgb(220, 194, 196);
      expect(result.seasonalProfile.season, ColorSeason.summer);
      expect(result.seasonalProfile.internationalName, 'Cool Summer');
      expect(result.seasonType, contains('Cool Summer'));
      expect(result.seasonalProfile.bestPalette.length, 6);
      expect(result.seasonalProfile.avoidPalette.length, 3);
    });

    test('buğday/esmer sıcak alt tonu Warm Autumn · Sıcak Sonbahar olarak sınıflandırır', () {
      final profile = SeasonalColorAnalyzer.classify(
        lab: const LabColor(58.0, 11.0, 22.0),
        undertone: 'Sıcak Alt Ton',
        luminance: 148.0,
      );
      expect(profile.season, ColorSeason.autumn);
      expect(profile.internationalName, 'Warm Autumn');
      expect(profile.displayTitle, 'Warm Autumn · Sıcak Sonbahar');
    });

    test('açık ve sıcak alt tonu Warm Spring · Sıcak İlkbahar olarak sınıflandırır', () {
      final profile = SeasonalColorAnalyzer.classify(
        lab: const LabColor(74.0, 10.0, 20.0),
        undertone: 'Sıcak Alt Ton',
        luminance: 185.0,
      );
      expect(profile.season, ColorSeason.spring);
      expect(profile.internationalName, 'Warm Spring');
    });

    test('derin ve soğuk alt tonu Cool Winter · Soğuk Kış olarak sınıflandırır', () {
      final profile = SeasonalColorAnalyzer.classify(
        lab: const LabColor(46.0, 12.0, 7.0),
        undertone: 'Soğuk Alt Ton',
        luminance: 118.0,
      );
      expect(profile.season, ColorSeason.winter);
      expect(profile.internationalName, 'Cool Winter');
    });
  });
}
