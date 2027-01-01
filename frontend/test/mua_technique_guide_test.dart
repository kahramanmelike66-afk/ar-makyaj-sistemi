import 'package:ar_makyaj_sistemi/models/face_makeup_geometry.dart';
import 'package:ar_makyaj_sistemi/models/makeup_category.dart';
import 'package:ar_makyaj_sistemi/models/makeup_state.dart';
import 'package:ar_makyaj_sistemi/models/mua_technique_guide.dart';
import 'package:ar_makyaj_sistemi/screens/mua_rehberi_ekrani.dart';
import 'package:ar_makyaj_sistemi/services/face_shape_analyzer.dart';
import 'package:ar_makyaj_sistemi/services/skin_tone_analyzer.dart';
import 'package:ar_makyaj_sistemi/widgets/mua_teknik_sayfasi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('MuaGuideCatalog', () {
    test('8 aktif kategorinin tamamını kapsar ve kaldırılan öğeleri içermez', () {
      expect(MuaGuideCatalog.techniques.length, 8);
      final categories =
          MuaGuideCatalog.techniques.map((t) => t.category).toSet();
      expect(
        categories,
        containsAll(const <MakeupCategory>[
          MakeupCategory.foundation,
          MakeupCategory.concealer,
          MakeupCategory.contour,
          MakeupCategory.eyebrow,
          MakeupCategory.eyeshadow,
          MakeupCategory.blush,
          MakeupCategory.lipLiner,
          MakeupCategory.lip,
        ]),
      );

      for (final g in MuaGuideCatalog.techniques) {
        expect(g.placementMap.trim(), isNotEmpty);
        expect(g.steps.length, greaterThanOrEqualTo(3));
        expect(g.brushAndTool.trim(), isNotEmpty);
        expect(g.proSecret.trim(), isNotEmpty);
        expect(g.commonMistake.trim(), isNotEmpty);

        final combined =
            '${g.title} ${g.subtitle} ${g.placementMap} ${g.steps.join(' ')} '
                    '${g.brushAndTool} ${g.proSecret} ${g.commonMistake}'
                .toLowerCase();
        expect(combined.contains('eyeliner'), isFalse);
        expect(combined.contains('simli'), isFalse);
        expect(combined.contains('shimmer'), isFalse);
      }
    });

    test('6 güzellik ve cilt bakım tiyosu eksiksiz tanımlanmıştır', () {
      expect(MuaGuideCatalog.beautyCareTips.length, 6);
      for (final tip in MuaGuideCatalog.beautyCareTips) {
        expect(tip.title.trim(), isNotEmpty);
        expect(tip.muaQuote.trim(), isNotEmpty);
        expect(tip.steps.length, greaterThanOrEqualTo(3));
        expect(tip.goldenRule.trim(), isNotEmpty);
      }
    });

    test('buildPersonalizedCoachNote yüz şekli ve cilt analizine göre kişiselleşir',
        () {
      final skin = SkinToneAnalyzer.sampleForLabel('Buğday Ten · Sıcak Alt Ton');
      final shape = FaceShapeAnalyzer.analyze(
        const FaceMakeupGeometry(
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
        ),
      );
      expect(shape, isNotNull);
      final note = MuaGuideCatalog.buildPersonalizedCoachNote(
        MakeupState(faceShapeResult: shape, skinAnalysis: skin),
      );
      expect(note, contains(shape!.shape.title));
      expect(note, contains(skin.undertone));
    });
  });

  testWidgets('MuaTeknikSayfasi sekmeler arası geçer ve kamerada dene tetikler',
      (WidgetTester tester) async {
    MakeupCategory? tried;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MuaTeknikSayfasi(
            state: const MakeupState(selectedCategory: MakeupCategory.contour),
            onTryCategoryOnCamera: (cat) => tried = cat,
          ),
        ),
      ),
    );

    expect(find.text('MUA Teknikleri & Bakım Rehberi'), findsOneWidget);
    expect(find.text('Heykelsi Kontür & Güneş Bronzerı'), findsOneWidget);

    await tester.tap(find.text('Bakım & Hazırlık (6)'));
    await tester.pumpAndSettle();
    expect(
      find.text('5 Dakikalık Skin Prep (Makyaj Öncesi Hazırlık)'),
      findsOneWidget,
    );

    await tester.tap(find.text('Makyaj Teknikleri (8)'));
    await tester.pumpAndSettle();
    final btn = find.text('Bu Katmanı Kamerada Dene');
    await tester.ensureVisible(btn);
    await tester.pumpAndSettle();
    await tester.tap(btn);
    await tester.pumpAndSettle();
    expect(tried, MakeupCategory.contour);
  });

  testWidgets('MuaRehberiEkrani Old Money atölyesini açar ve deneme tetikler',
      (WidgetTester tester) async {
    MakeupCategory? tried;
    await tester.pumpWidget(
      MaterialApp(
        home: MuaRehberiEkrani(
          onTryCategoryInCamera: (cat) => tried = cat,
        ),
      ),
    );

    expect(find.text('MUA Atölyesi'), findsOneWidget);
    expect(find.text('Heykelsi Kontür & Güneş Bronzerı'), findsOneWidget);

    final btn = find.text('Kontür Katmanını Kamerada Dene');
    await tester.scrollUntilVisible(
      btn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(btn);
    await tester.pumpAndSettle();
    expect(tried, MakeupCategory.contour);
  });
}
