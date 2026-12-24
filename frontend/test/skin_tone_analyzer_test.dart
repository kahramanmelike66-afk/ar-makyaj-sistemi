import 'dart:ui';
import 'package:ar_makyaj_sistemi/models/face_makeup_geometry.dart';
import 'package:ar_makyaj_sistemi/services/skin_tone_analyzer.dart';
import 'package:ar_makyaj_sistemi/services/skin_tone_recommender.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SkinToneAnalyzer.classifyRgb', () {
    test('açık ve soğuk alt tonu doğru sınıflandırır', () {
      final result = SkinToneAnalyzer.classifyRgb(222, 198, 200);
      expect(result.toneDepth, 'Açık Ten');
      expect(result.undertone, 'Soğuk Alt Ton');
    });

    test('buğday ve sıcak alt tonu doğru sınıflandırır', () {
      final result = SkinToneAnalyzer.classifyRgb(198, 162, 124);
      expect(result.toneDepth, 'Buğday Ten');
      expect(result.undertone, 'Sıcak Alt Ton');
    });

    test('esmer teni doğru sınıflandırır', () {
      final result = SkinToneAnalyzer.classifyRgb(112, 82, 66);
      expect(result.toneDepth, 'Esmer Ten');
    });
  });

  group('FaceMakeupGeometry.mapPointToCanvas', () {
    test('ön kamera aynalama ve cover ölçeklemesini doğru uygular', () {
      const geometry = FaceMakeupGeometry(
        imageSize: Size(100, 200),
        boundingBox: Rect.fromLTWH(20, 40, 60, 80),
        isMirrored: true,
      );

      // Aynı en-boy oranında (2x ölçek): (25, 50) -> ölçeklenmiş (50, 100) -> aynalanmış (150, 100)
      final mapped = geometry.mapPointToCanvas(
        const Offset(25, 50),
        const Size(200, 400),
      );
      expect(mapped.dx, closeTo(150, 0.01));
      expect(mapped.dy, closeTo(100, 0.01));
    });

    test('arka kamerada aynalama yapmaz', () {
      const geometry = FaceMakeupGeometry(
        imageSize: Size(100, 200),
        boundingBox: Rect.fromLTWH(20, 40, 60, 80),
        isMirrored: false,
      );

      final mapped = geometry.mapPointToCanvas(
        const Offset(25, 50),
        const Size(200, 400),
      );
      expect(mapped.dx, closeTo(50, 0.01));
      expect(mapped.dy, closeTo(100, 0.01));
    });
  });

  group('SkinToneRecommender', () {
    test('soğuk alt ton için Romantik Gül stili önerir', () {
      final rec = SkinToneRecommender.recommendForLabel('Açık Ten · Soğuk Alt Ton');
      expect(rec.recommendedPreset.name, 'Romantik Gül');
      expect(rec.recommendedLip.name, 'Gül Kurusu');
    });

    test('sıcak alt ton için Sıcak Bronz stili önerir', () {
      final rec = SkinToneRecommender.recommendForLabel('Buğday Ten · Sıcak Alt Ton');
      expect(rec.recommendedPreset.name, 'Sıcak Bronz');
      expect(rec.recommendedBlush.name, 'Şeftali');
    });

    test('zeytin alt tonu doğru sınıflandırır ve uyumlu ürün önerir', () {
      final sample = SkinToneAnalyzer.sampleForLabel('Buğday Ten · Zeytin Alt Ton');
      expect(sample.undertone, 'Zeytin Alt Ton');
      expect(sample.seasonType, contains('Zeytin'));
      expect(sample.itaAngle, isNotNaN);

      final rec = SkinToneRecommender.recommendForLabel(sample.displayLabel);
      expect(rec.recommendedLip.name, 'Tarçın Nude');
      expect(rec.recommendedEyeshadow.name, 'Zeytin Altın');
      expect(rec.avoidTip, isNotEmpty);
    });
  });
}
