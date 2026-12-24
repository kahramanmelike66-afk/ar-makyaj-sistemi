import 'package:ar_makyaj_sistemi/models/face_makeup_geometry.dart';
import 'package:ar_makyaj_sistemi/models/makeup_category.dart';
import 'package:ar_makyaj_sistemi/models/makeup_palette.dart';
import 'package:ar_makyaj_sistemi/models/makeup_state.dart';
import 'package:ar_makyaj_sistemi/models/makeup_texture.dart';
import 'package:ar_makyaj_sistemi/services/color_calibration_service.dart';
import 'package:ar_makyaj_sistemi/widgets/makeup_overlay_painter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Sarı Ampul Işık Kalibrasyonu & Doku Kontrolü', () {
    test('Sarı ampul telafisi aşırı sarı tungsten kaymasını (b*) nötrler', () {
      // Sarı ev ampulü altında sarıya kaymış ten rengi
      const yellowBulbSkin = Color(0xFFE0B46A);
      final rawLab = ColorCalibrationService.srgbToLab(yellowBulbSkin);
      final corrected = ColorCalibrationService.neutralizeYellowBulbCast(
        yellowBulbSkin,
        enabled: true,
      );
      final correctedLab = ColorCalibrationService.srgbToLab(corrected);

      expect(ColorCalibrationService.yellowBulbCastLevel(yellowBulbSkin),
          greaterThan(0.3));
      expect(correctedLab.b, lessThan(rawLab.b - 3.0));
    });

    test('MakeupState ruj, göz farı ve allık dokusunu bağımsız günceller', () {
      const base = MakeupState(selectedCategory: MakeupCategory.lip);
      final glossyLip = base.withActiveTexture(MakeupTexture.glossy);
      expect(glossyLip.lipTexture, MakeupTexture.glossy);
      expect(glossyLip.eyeshadowTexture, MakeupTexture.matte);

      final glossyEye = glossyLip
          .copyWith(selectedCategory: MakeupCategory.eyeshadow)
          .withActiveTexture(MakeupTexture.glossy);
      expect(glossyEye.eyeshadowTexture, MakeupTexture.glossy);
      expect(glossyEye.lipTexture, MakeupTexture.glossy);
    });

    testWidgets('MakeupOverlayPainter Mat ve Parlak (Glossy) dokuları hatasız çizer',
        (WidgetTester tester) async {
      const geometry = FaceMakeupGeometry(
        imageSize: Size(300, 400),
        boundingBox: Rect.fromLTWH(50, 60, 200, 260),
        faceOval: [
          Offset(150, 60),
          Offset(220, 100),
          Offset(240, 190),
          Offset(215, 280),
          Offset(150, 320),
          Offset(85, 280),
          Offset(60, 190),
          Offset(80, 100),
        ],
        upperLipTop: [Offset(120, 250), Offset(150, 245), Offset(180, 250)],
        upperLipBottom: [Offset(122, 256), Offset(150, 254), Offset(178, 256)],
        lowerLipTop: [Offset(122, 258), Offset(150, 260), Offset(178, 258)],
        lowerLipBottom: [Offset(120, 268), Offset(150, 272), Offset(180, 268)],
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
      );

      for (final tex in MakeupTexture.values) {
        final state = const MakeupState()
            .applyPreset(MakeupCatalog.presets[2])
            .copyWith(
              lipTexture: tex,
              eyeshadowTexture: tex,
              blushTexture: tex,
            );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 300,
                height: 400,
                child: CustomPaint(
                  painter: MakeupOverlayPainter(
                    geometry: geometry,
                    state: state,
                    ambientSkinColor: const Color(0xFFE0B46A),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      }
    });
  });
}
