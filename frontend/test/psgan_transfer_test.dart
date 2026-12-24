import 'package:ar_makyaj_sistemi/models/face_expression.dart';
import 'package:ar_makyaj_sistemi/models/face_makeup_geometry.dart';
import 'package:ar_makyaj_sistemi/models/makeup_state.dart';
import 'package:ar_makyaj_sistemi/models/psgan_transfer_models.dart';
import 'package:ar_makyaj_sistemi/services/psgan_makeup_transfer_service.dart';
import 'package:ar_makyaj_sistemi/widgets/makeup_overlay_painter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('PsganMakeupTransferService', () {
    test('MDNet stil damıtımı referans tene göre bölgesel pigment ve yoğunluk üretir',
        () {
      final style = PsganMakeupTransferService.distillStyleFromSamples(
        id: 'test_ref',
        name: 'Test Referans',
        subtitle: 'Test',
        sourceLabel: 'Test',
        referenceSkin: const Color(0xFFE4C4A8),
        sampledLip: const Color(0xFFA81D2C),
        sampledEyeshadow: const Color(0xFF5D4236),
        sampledBlush: const Color(0xFFDF8599),
        sampledEyebrow: const Color(0xFF422F26),
      );

      expect(style.lipColor, isNotNull);
      expect(style.lipIntensity, greaterThan(0.6));
      expect(style.eyeshadowColor, isNotNull);
      expect(style.blushColor, isNotNull);
      expect(style.concealerColor, isNotNull);
    });

    test('Kısmi Transfer (Partial Transfer) yalnızca seçili bölgeleri aktarır', () {
      final ref = PsganReferenceCatalog.studioReferences.first;
      final transferred = PsganMakeupTransferService.buildTransferredState(
        primaryStyle: ref,
        config: const PsganTransferConfig(
          transferStrength: 0.80,
          transferLips: true,
          transferEyes: false,
          transferBlush: false,
          transferSkin: false,
          transferBrows: false,
        ),
        currentState: const MakeupState(),
      );

      expect(transferred.lipColor, isNotNull);
      expect(transferred.eyeshadowColor, isNull);
      expect(transferred.blushColor, isNull);
      expect(transferred.foundationColor, isNull);
      expect(transferred.eyebrowColor, isNull);
    });

    test('İki referans stil karışımı (OKLab interpolasyon) ara renk üretir', () {
      final redCarpet = PsganReferenceCatalog.studioReferences[0];
      final cleanGirl = PsganReferenceCatalog.studioReferences[4];

      final mixed = PsganMakeupTransferService.interpolateStyles(
        redCarpet,
        cleanGirl,
        0.5,
      );

      expect(mixed.name, contains('×'));
      expect(mixed.lipColor, isNotNull);
      expect(mixed.lipColor!.toARGB32(), isNot(redCarpet.lipColor!.toARGB32()));
      expect(mixed.lipColor!.toARGB32(), isNot(cleanGirl.lipColor!.toARGB32()));
    });

    testWidgets(
        'PSGAN aktarımı yana dönük poz (yaw=30°) ve gülen açık ağızda diş maskelemesiyle hatasız çizer',
        (WidgetTester tester) async {
      final transferred = PsganMakeupTransferService.buildTransferredState(
        primaryStyle: PsganReferenceCatalog.studioReferences.first,
        config: const PsganTransferConfig(transferStrength: 0.9),
        currentState: const MakeupState(),
      );

      const posedSmilingFace = FaceMakeupGeometry(
        imageSize: Size(300, 400),
        boundingBox: Rect.fromLTWH(50, 60, 200, 260),
        headYawDeg: 30.0,
        headRollDeg: 8.0,
        upperLipTop: [Offset(110, 240), Offset(150, 234), Offset(190, 240)],
        upperLipBottom: [Offset(115, 248), Offset(150, 244), Offset(185, 248)],
        lowerLipTop: [Offset(115, 260), Offset(150, 264), Offset(185, 260)],
        lowerLipBottom: [Offset(110, 272), Offset(150, 278), Offset(190, 272)],
        leftEye: [
          Offset(95, 160),
          Offset(110, 152),
          Offset(125, 160),
          Offset(110, 166),
        ],
        rightEye: [
          Offset(175, 160),
          Offset(190, 152),
          Offset(205, 160),
          Offset(190, 166),
        ],
        leftEyebrowBottom: [Offset(92, 138), Offset(110, 132), Offset(128, 138)],
        rightEyebrowBottom: [Offset(172, 138), Offset(190, 132), Offset(208, 138)],
        leftCheekCenter: Offset(102, 210),
        rightCheekCenter: Offset(198, 210),
        expression: FacialExpressionResult(
          primary: FacialExpressionType.smiling,
          smileScore: 0.88,
          mouthOpenScore: 0.55,
          meshPointCount: 468,
          headYawDeg: 30.0,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 300,
              height: 400,
              child: CustomPaint(
                painter: MakeupOverlayPainter(
                  geometry: posedSmilingFace,
                  state: transferred,
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
