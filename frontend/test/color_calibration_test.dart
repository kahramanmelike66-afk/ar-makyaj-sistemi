import 'dart:math' as math;
import 'dart:ui';
import 'package:ar_makyaj_sistemi/models/face_makeup_geometry.dart';
import 'package:ar_makyaj_sistemi/services/color_calibration_service.dart';
import 'package:ar_makyaj_sistemi/services/face_geometry_smoother.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ColorCalibrationService (CIE Lab)', () {
    test('sRGB -> CIE Lab -> sRGB dönüşümü rengi korur', () {
      const sample = Color(0xFFAF5762);
      final lab = ColorCalibrationService.srgbToLab(sample);
      final roundTrip = ColorCalibrationService.labToSrgb(lab);

      expect((roundTrip.r - sample.r).abs(), lessThan(0.015));
      expect((roundTrip.g - sample.g).abs(), lessThan(0.015));
      expect((roundTrip.b - sample.b).abs(), lessThan(0.015));
    });

    test('aşırı doygun fosforlu rengi doğal kozmetik kroma sınırına çeker', () {
      const neonPink = Color(0xFFFF0099);
      final rawLab = ColorCalibrationService.srgbToLab(neonPink);
      final rawChroma = math.sqrt(rawLab.a * rawLab.a + rawLab.b * rawLab.b);

      final calibrated = ColorCalibrationService.calibrateCosmeticColor(
        pigment: neonPink,
        ambientSkinColor: const Color(0xFFD6AE92),
        maxChroma: 38.0,
      );
      final calLab = ColorCalibrationService.srgbToLab(calibrated);
      final calChroma = math.sqrt(calLab.a * calLab.a + calLab.b * calLab.b);

      expect(rawChroma, greaterThan(70.0));
      expect(calChroma, lessThan(45.0));
    });

    test('loş ortam ışığında pigment parlaklığı doğal olarak koyulaşır', () {
      const lipstick = Color(0xFFC25864);
      final bright = ColorCalibrationService.calibrateCosmeticColor(
        pigment: lipstick,
        ambientSkinColor: const Color(0xFFEBD2BE),
      );
      final dim = ColorCalibrationService.calibrateCosmeticColor(
        pigment: lipstick,
        ambientSkinColor: const Color(0xFF6B5446),
      );

      final brightLab = ColorCalibrationService.srgbToLab(bright);
      final dimLab = ColorCalibrationService.srgbToLab(dim);
      expect(dimLab.l, lessThan(brightLab.l));
    });

    test('OKLab sRGB -> OKLab -> sRGB dönüşümü insan gözü tonunu kaymasız korur', () {
      const rose = Color(0xFFAF5762);
      final ok = ColorCalibrationService.srgbToOklab(rose);
      final back = ColorCalibrationService.oklabToSrgb(ok);
      expect((back.r - rose.r).abs(), lessThan(0.01));
      expect((back.g - rose.g).abs(), lessThan(0.01));
      expect((back.b - rose.b).abs(), lessThan(0.01));
    });

    test('Bradford LMS + fiziksel deri-pigment füzyonu esmer tende rengi cilde uyarlar', () {
      const blush = Color(0xFFDF8599);
      final onFair = ColorCalibrationService.fusePigmentWithSkin(
        pigment: blush,
        ambientSkinColor: const Color(0xFFF0D5C2),
        skinTransmittance: 0.44,
      );
      final onDeep = ColorCalibrationService.fusePigmentWithSkin(
        pigment: blush,
        ambientSkinColor: const Color(0xFF7B503B),
        skinTransmittance: 0.44,
      );
      final fairLab = ColorCalibrationService.srgbToLab(onFair);
      final deepLab = ColorCalibrationService.srgbToLab(onDeep);
      expect(deepLab.l, lessThan(fairLab.l));
    });

    test('CIEDE2000 (ΔE00) aynı renkte 0, yakın renkte küçük, zıt renkte büyük döner', () {
      final rose = ColorCalibrationService.srgbToLab(const Color(0xFFAF5762));
      final similarRose = ColorCalibrationService.srgbToLab(const Color(0xFFB35A66));
      final green = ColorCalibrationService.srgbToLab(const Color(0xFF235743));

      expect(ColorCalibrationService.deltaE2000(rose, rose), closeTo(0.0, 0.001));
      expect(ColorCalibrationService.deltaE2000(rose, similarRose), lessThan(3.0));
      expect(ColorCalibrationService.deltaE2000(rose, green), greaterThan(30.0));
    });
  });

  group('FaceGeometrySmoother', () {
    FaceMakeupGeometry sampleFace(double dx, double yaw) => FaceMakeupGeometry(
          imageSize: const Size(300, 400),
          boundingBox: Rect.fromLTWH(50 + dx, 60, 180, 220),
          leftCheekCenter: Offset(100 + dx, 180),
          rightCheekCenter: Offset(190 + dx, 180),
          headYawDeg: yaw,
        );

    test('kısa süreli yüz kaybında (1-2 kare) son konumu korur', () {
      final smoother = FaceGeometrySmoother();
      final first = smoother.update(sampleFace(0, 0));
      expect(first, isNotNull);

      final missed1 = smoother.update(null);
      expect(missed1, isNotNull);
      expect(missed1!.boundingBox.left, closeTo(50, 0.01));

      // 11. kayıp karede sıfırlanır (arada görünürlük yumuşakça azalır)
      for (int i = 0; i < 9; i++) {
        smoother.update(null);
      }
      expect(smoother.visibility, lessThan(1.0));
      final missed11 = smoother.update(null);
      expect(missed11, isNull);
    });

    test('hızlı baş hareketinde yumuşak ama gecikmesiz takip eder', () {
      final smoother = FaceGeometrySmoother();
      smoother.update(sampleFace(0, 0));
      final moved = smoother.update(sampleFace(40, 22))!;

      // Hızlı harekette yeni konuma %70'ten fazla yaklaşır (gecikmesiz takip)
      expect(moved.boundingBox.left, greaterThan(78.0));
      expect(moved.headYawDeg, greaterThan(15.0));
    });
  });
}
