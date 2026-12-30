import 'package:ar_makyaj_sistemi/models/makeup_state.dart';
import 'package:ar_makyaj_sistemi/services/color_calibration_service.dart';
import 'package:ar_makyaj_sistemi/services/contrast_color_analyzer.dart';
import 'package:ar_makyaj_sistemi/services/personal_report_exporter.dart';
import 'package:ar_makyaj_sistemi/services/skin_tone_analyzer.dart';
import 'package:ar_makyaj_sistemi/widgets/kontrast_renk_sayfasi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('ContrastColorAnalyzer', () {
    test('Düşük, Orta ve Yüksek yüz kontrastını ΔL* değerine göre doğru sınıflar',
        () {
      const skinColor = Color(0xFFDAB496);
      final skinLab = ColorCalibrationService.srgbToLab(skinColor);

      final low = ContrastColorAnalyzer.analyze(
        skinColor: skinColor,
        skinLab: skinLab,
        undertone: 'Sıcak Alt Ton',
        eyeColor: const Color(0xFFAB876A),
        hairBrowColor: const Color(0xFFA07C5F),
      );
      expect(low.level, FacialContrastLevel.low);
      expect(low.deltaL, lessThan(24.0));
      expect(low.hasLiveFeatureSample, isTrue);

      final medium = ContrastColorAnalyzer.analyze(
        skinColor: skinColor,
        skinLab: skinLab,
        undertone: 'Nötr Alt Ton',
        eyeColor: const Color(0xFF8A6E5C),
        hairBrowColor: const Color(0xFF806454),
      );
      expect(medium.level, FacialContrastLevel.medium);
      expect(medium.deltaL, inInclusiveRange(24.0, 41.99));

      final high = ContrastColorAnalyzer.analyze(
        skinColor: skinColor,
        skinLab: skinLab,
        undertone: 'Soğuk Alt Ton',
        eyeColor: const Color(0xFF28201E),
        hairBrowColor: const Color(0xFF181414),
      );
      expect(high.level, FacialContrastLevel.high);
      expect(high.deltaL, greaterThanOrEqualTo(42.0));
    });

    test('CIE L*C*h° 180° ana kontrast ve ±150° split-kontrast açılarını doğru hesaplar',
        () {
      const skin = Color(0xFFC69D7C);
      final skinLab = ColorCalibrationService.srgbToLab(skin);
      final report = ContrastColorAnalyzer.analyze(
        skinColor: skin,
        skinLab: skinLab,
        undertone: 'Sıcak Alt Ton',
      );

      double diff180 = (report.primaryContrast.hueAngleDeg -
              ((skinLab.hueDegrees + 180.0) % 360.0))
          .abs();
      if (diff180 > 180) diff180 = 360 - diff180;
      expect(diff180, lessThan(0.5));

      expect(report.splitContrasts.length, 2);
      expect(report.primaryContrast.hexCode, matches(RegExp(r'^#[0-9A-F]{6}$')));
      for (final split in report.splitContrasts) {
        expect(split.hexCode, matches(RegExp(r'^#[0-9A-F]{6}$')));
      }
      expect(report.hasLiveFeatureSample, isFalse);
    });

    test('buildRecommendedMakeupState 5 aktif kontrast katmanını uygun yoğunlukla üretir',
        () {
      final skin = SkinToneAnalyzer.classifyRgb(220, 194, 196);
      final report = ContrastColorAnalyzer.analyze(
        skinColor: skin.averageSkinColor,
        skinLab: skin.labColor,
        undertone: skin.undertone,
        eyeColor: const Color(0xFF2F3A42),
        hairBrowColor: const Color(0xFF1D1A1C),
      );

      final recommended = report.buildRecommendedMakeupState(
        skinToneLabel: skin.displayLabel,
        skinAnalysis: skin,
      );
      expect(recommended.lipColor, report.recommendedLip.color);
      expect(recommended.lipLinerColor, report.recommendedLipLiner.color);
      expect(recommended.eyeshadowColor, report.recommendedEyeshadow.color);
      expect(recommended.blushColor, report.recommendedBlush.color);
      expect(recommended.contourColor, report.recommendedContour.color);
      expect(recommended.lipIntensity, greaterThanOrEqualTo(0.75));
    });

    test('PersonalReportExporter metin ve HTML raporda kontrast rengini ve ΔL* değerini içerir',
        () {
      final skin = SkinToneAnalyzer.sampleForLabel('Buğday Ten · Sıcak Alt Ton');
      final contrast = skin.effectiveContrastReport;
      final state = const MakeupState();

      final text = PersonalReportExporter.buildTextReport(
        skinResult: skin,
        state: state,
      );
      final html = PersonalReportExporter.buildHtmlReport(
        skinResult: skin,
        state: state,
      );

      expect(text, contains('Yüz Kontrastı:'));
      expect(text, contains(contrast.primaryContrast.hexCode));
      expect(text, contains(contrast.level.title));
      expect(html, contains('Yüz Kontrastı:'));
      expect(html, contains(contrast.primaryContrast.hexCode));
      expect(html, contains(contrast.primaryContrast.name));
    });

    testWidgets('KontrastRenkSayfasi açılır ve Kontrast Makyajını Yüzümde Dene çalışır',
        (WidgetTester tester) async {
      MakeupState? applied;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: KontrastRenkSayfasi(
              state: const MakeupState(),
              onApplyContrastMakeup: (s) => applied = s,
              onApplySingleColor: (_, _) {},
            ),
          ),
        ),
      );

      expect(find.text('Kontrast Rengim & Yüz Kontrastı'), findsOneWidget);
      expect(find.textContaining('ANA KONTRAST RENGİN'), findsOneWidget);
      expect(find.textContaining('Yüz Kontrastın:'), findsOneWidget);

      final btn = find.text('Kontrast Makyajını Yüzümde Dene');
      await tester.ensureVisible(btn);
      await tester.pumpAndSettle();
      await tester.tap(btn);
      await tester.pumpAndSettle();

      expect(applied, isNotNull);
      expect(applied!.lipColor, isNotNull);
      expect(applied!.contourColor, isNotNull);
      expect(applied!.lipLinerColor, isNotNull);
    });
  });
}
