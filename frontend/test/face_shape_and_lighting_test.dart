import 'package:ar_makyaj_sistemi/models/face_makeup_geometry.dart';
import 'package:ar_makyaj_sistemi/models/lighting_simulation.dart';
import 'package:ar_makyaj_sistemi/services/color_calibration_service.dart';
import 'package:ar_makyaj_sistemi/services/face_shape_analyzer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('FaceShapeAnalyzer', () {
    test('dengeli oranları Oval Yüz olarak sınıflandırır', () {
      final result = FaceShapeAnalyzer.classifyRatios(
        heightToWidthRatio: 1.33,
        foreheadToJawRatio: 1.08,
        cheekToJawRatio: 1.18,
      );
      expect(result.shape, FaceShapeType.oval);
      expect(result.confidencePercent, inInclusiveRange(80, 99));
    });

    test('düşük boy/en ve yumuşak çeneyi Yuvarlak Yüz olarak sınıflandırır', () {
      final result = FaceShapeAnalyzer.classifyRatios(
        heightToWidthRatio: 1.15,
        foreheadToJawRatio: 1.06,
        cheekToJawRatio: 1.22,
      );
      expect(result.shape, FaceShapeType.round);
      expect(result.blushProfile.offsetYFactor, lessThan(0));
      expect(result.blushProfile.extraTiltRad, greaterThan(0));
    });

    test('geniş çene oranını Kare Yüz olarak sınıflandırır', () {
      final result = FaceShapeAnalyzer.classifyRatios(
        heightToWidthRatio: 1.20,
        foreheadToJawRatio: 1.02,
        cheekToJawRatio: 1.07,
      );
      expect(result.shape, FaceShapeType.square);
    });

    test('geniş alın ve dar çeneyi Kalp Yüz olarak sınıflandırır', () {
      final result = FaceShapeAnalyzer.classifyRatios(
        heightToWidthRatio: 1.30,
        foreheadToJawRatio: 1.28,
        cheekToJawRatio: 1.34,
      );
      expect(result.shape, FaceShapeType.heart);
      expect(result.blushProfile.offsetYFactor, greaterThan(0));
    });

    test('yüksek boy/en oranını Uzun Yüz olarak sınıflandırır', () {
      final result = FaceShapeAnalyzer.classifyRatios(
        heightToWidthRatio: 1.54,
        foreheadToJawRatio: 1.08,
        cheekToJawRatio: 1.16,
      );
      expect(result.shape, FaceShapeType.long);
      expect(result.blushProfile.radiusXScale, greaterThan(1.05));
    });

    test('baş çok yana dönükken (|yaw| > 22) analiz null döner', () {
      const geometry = FaceMakeupGeometry(
        imageSize: Size(400, 600),
        boundingBox: Rect.fromLTWH(100, 100, 200, 260),
        headYawDeg: 32.0,
        faceOval: [
          Offset(200, 100),
          Offset(280, 150),
          Offset(300, 230),
          Offset(275, 310),
          Offset(200, 360),
          Offset(125, 310),
          Offset(100, 230),
          Offset(120, 150),
        ],
      );
      expect(FaceShapeAnalyzer.analyze(geometry), isNull);
    });
  });

  group('LightingSimulation (CIE Lab)', () {
    test('Doğal mod rengi değiştirmez', () {
      const base = Color(0xFFAF5762);
      final out = ColorCalibrationService.applyLightingSimulation(
        base,
        LightingMode.natural,
      );
      expect(out.toARGB32(), base.toARGB32());
    });

    test('Akşam 2900K ışığı pigmenti ısıtır ve hafif koyulaştırır', () {
      const base = Color(0xFFAF5762);
      final baseLab = ColorCalibrationService.srgbToLab(base);
      final warm = ColorCalibrationService.applyLightingSimulation(
        base,
        LightingMode.evening,
      );
      final warmLab = ColorCalibrationService.srgbToLab(warm);
      expect(warmLab.b, greaterThan(baseLab.b));
      expect(warmLab.l, lessThan(baseLab.l));
    });

    test('Ofis 4200K ışığı pigmenti hafif soğutur', () {
      const base = Color(0xFFD25A4D);
      final baseLab = ColorCalibrationService.srgbToLab(base);
      final office = ColorCalibrationService.applyLightingSimulation(
        base,
        LightingMode.office,
      );
      final officeLab = ColorCalibrationService.srgbToLab(office);
      expect(officeLab.b, lessThan(baseLab.b));
    });
  });
}
