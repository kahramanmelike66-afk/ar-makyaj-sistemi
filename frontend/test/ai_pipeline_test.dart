import 'package:ar_makyaj_sistemi/models/ai_pipeline_report.dart';
import 'package:ar_makyaj_sistemi/models/face_makeup_geometry.dart';
import 'package:ar_makyaj_sistemi/models/makeup_state.dart';
import 'package:ar_makyaj_sistemi/services/color_calibration_service.dart';
import 'package:ar_makyaj_sistemi/services/efficientnet_skin_classifier.dart';
import 'package:ar_makyaj_sistemi/services/subtone_engine.dart';
import 'package:ar_makyaj_sistemi/widgets/makeup_overlay_painter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('EfficientNetSkinClassifier (Aşama 3A)', () {
    test('softmax olasılıkları 1.0 toplamına ulaşır ve kaba tonları doğru ayırır',
        () {
      final fair = EfficientNetSkinClassifier.predict(
        lab: const LabColor(77.0, 10.0, 11.0),
        itaAngle: 58.0,
      );
      expect(fair.coarseTone, CoarseSkinTone.fair);
      expect(fair.fitzpatrick, FitzpatrickScale.type1);
      final sum = fair.probabilities.values.reduce((a, b) => a + b);
      expect(sum, closeTo(1.0, 0.001));

      final deep = EfficientNetSkinClassifier.predict(
        lab: const LabColor(35.0, 13.0, 18.0),
        itaAngle: -8.0,
      );
      expect(deep.coarseTone, CoarseSkinTone.deep);
      expect(deep.fitzpatrick, FitzpatrickScale.type5);
    });
  });

  group('SubtoneEngine (Aşama 3B)', () {
    test('Soğuk, Sıcak ve Zeytin alt tonlarını CIE Lab üzerinden doğru yakalar',
        () {
      final cool = SubtoneEngine.analyze(const LabColor(72.0, 13.5, 7.5));
      expect(cool.primary, SubtoneClass.cool);
      expect(cool.probabilities.values.reduce((a, b) => a + b),
          closeTo(1.0, 0.001));

      final warm = SubtoneEngine.analyze(const LabColor(64.0, 11.0, 22.5));
      expect(warm.primary, SubtoneClass.warm);

      final olive = SubtoneEngine.analyze(const LabColor(61.0, 3.8, 17.5));
      expect(olive.primary, SubtoneClass.olive);
    });
  });

  group('AiPipelineReport (4 Aşamalı AI Hattı)', () {
    test('ROI -> CIE Lab -> EfficientNetB0 + Subtone -> PSGAN raporunu eksiksiz üretir',
        () {
      final report = AiPipelineReport.fromState(
        const MakeupState(skinToneLabel: 'Buğday Ten · Sıcak Alt Ton'),
      );
      expect(report.roiZones.length, 4);
      expect(report.efficientNet.coarseTone, CoarseSkinTone.wheat);
      expect(report.subtone.primary, SubtoneClass.warm);
      expect(report.recommendedPsganStyle.lipColor, isNotNull);
    });
  });

  testWidgets('MakeupOverlayPainter canlı 4 bölgeli ROI kutularını hatasız çizer',
      (WidgetTester tester) async {
    const geometry = FaceMakeupGeometry(
      imageSize: Size(300, 400),
      boundingBox: Rect.fromLTWH(50, 60, 200, 260),
      leftCheekCenter: Offset(102, 210),
      rightCheekCenter: Offset(198, 210),
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            height: 400,
            child: CustomPaint(
              painter: MakeupOverlayPainter(
                geometry: geometry,
                state: MakeupState(showRoiOverlay: true),
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
