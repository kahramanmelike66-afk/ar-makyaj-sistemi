import 'package:ar_makyaj_sistemi/models/makeup_state.dart';
import 'package:ar_makyaj_sistemi/models/seasonal_color_profile.dart';
import 'package:ar_makyaj_sistemi/services/color_calibration_service.dart';
import 'package:ar_makyaj_sistemi/services/personal_report_exporter.dart';
import 'package:ar_makyaj_sistemi/services/skin_health_analyzer.dart';
import 'package:ar_makyaj_sistemi/services/skin_tone_analyzer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('12 Mevsim Armocromia', () {
    test('all12Seasons tam 12 benzersiz alt mevsim içerir', () {
      expect(SeasonalColorAnalyzer.all12Seasons.length, 12);
      final ids = SeasonalColorAnalyzer.all12Seasons.map((s) => s.id).toSet();
      expect(ids.length, 12);
    });

    test('classify12Season parlaklık ve kromaya göre doğru alt tipi seçer', () {
      final softSummer = SeasonalColorAnalyzer.classify12Season(
        lab: const LabColor(68.0, 6.0, 8.0),
        undertone: 'Soğuk Alt Ton',
        luminance: 175.0,
      );
      expect(softSummer.id, 'soft_summer');

      final lightSpring = SeasonalColorAnalyzer.classify12Season(
        lab: const LabColor(76.0, 8.0, 14.0),
        undertone: 'Sıcak Alt Ton',
        luminance: 202.0,
      );
      expect(lightSpring.id, 'light_spring');

      final deepAutumn = SeasonalColorAnalyzer.classify12Season(
        lab: const LabColor(48.0, 9.0, 18.0),
        undertone: 'Sıcak Alt Ton',
        luminance: 120.0,
      );
      expect(deepAutumn.id, 'deep_autumn');

      final brightWinter = SeasonalColorAnalyzer.classify12Season(
        lab: const LabColor(52.0, 16.0, 16.0),
        undertone: 'Soğuk Alt Ton',
        luminance: 130.0,
      );
      expect(brightWinter.id, 'bright_winter');
    });
  });

  group('SkinHealthAnalyzer (AI Cilt Sağlığı)', () {
    test('dengeli cilt homojen olmayan ve kızarık ciltten yüksek skor alır', () {
      final evenSkin = SkinHealthAnalyzer.analyzeFromLabSamples(const [
        LabColor(66.0, 9.5, 14.0),
        LabColor(66.5, 9.8, 14.2),
        LabColor(65.8, 9.4, 13.8),
        LabColor(66.2, 9.6, 14.1),
      ]);

      final unevenRedSkin = SkinHealthAnalyzer.analyzeFromLabSamples(const [
        LabColor(55.0, 18.5, 12.0),
        LabColor(74.0, 11.0, 15.0),
        LabColor(62.0, 22.0, 11.5),
        LabColor(69.0, 14.0, 14.0),
      ]);

      expect(evenSkin.overallScore, greaterThan(unevenRedSkin.overallScore));
      expect(evenSkin.toneEvennessScore, greaterThan(unevenRedSkin.toneEvennessScore));
      expect(evenSkin.rednessBalanceScore, greaterThan(unevenRedSkin.rednessBalanceScore));
      expect(unevenRedSkin.primerAdvice, isNotEmpty);
      expect(unevenRedSkin.concealerAdvice, isNotEmpty);
    });
  });

  group('PersonalReportExporter', () {
    test('metin ve HTML raporu CIE Lab, ITA, 12 Mevsim, cilt sağlığı ve HEX içerir', () {
      final skinResult = SkinToneAnalyzer.classifyRgb(200, 164, 128);
      const state = MakeupState(lipColor: Color(0xFFA91B2B));

      final text = PersonalReportExporter.buildTextReport(
        skinResult: skinResult,
        state: state,
      );
      expect(text, contains('CIE L*a*b*:'));
      expect(text, contains('ITA°:'));
      expect(text, contains('12 Mevsim Armocromia:'));
      expect(text, contains('AI Cilt Sağlığı:'));
      expect(text, contains('#A91B2B'));

      final html = PersonalReportExporter.buildHtmlReport(
        skinResult: skinResult,
        state: state,
      );
      expect(html, contains('<!doctype html>'));
      expect(html, contains('MAISON DE BEAUTÉ'));
      expect(html, contains('#A91B2B'));
      expect(html, contains('AI Cilt Sağlığı:'));
    });
  });
}
