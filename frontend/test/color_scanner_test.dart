import 'dart:typed_data';
import 'package:ar_makyaj_sistemi/models/makeup_category.dart';
import 'package:ar_makyaj_sistemi/services/color_scanner_service.dart';
import 'package:ar_makyaj_sistemi/widgets/renk_tarayici_katmani.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

void main() {
  group('ColorScannerService', () {
    test('extractColorFromImageBytes dergi/ürün fotoğrafından merkez rengi doğru çıkarır',
        () {
      // Beyaz arka plan ortasında #A91B2B (kırmızı ruj) olan 40x40 PNG oluştur
      final canvas = img.Image(width: 40, height: 40);
      img.fill(canvas, color: img.ColorRgb8(255, 255, 255));
      for (int y = 10; y < 30; y++) {
        for (int x = 10; x < 30; x++) {
          canvas.setPixelRgb(x, y, 169, 27, 43);
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(canvas));

      final extracted = ColorScannerService.extractColorFromImageBytes(pngBytes);
      expect(extracted, isNotNull);
      expect((extracted!.r * 255).round(), closeTo(169, 4));
      expect((extracted.g * 255).round(), closeTo(27, 4));
      expect((extracted.b * 255).round(), closeTo(43, 4));
    });

    test('buildReport okutulan renk için #HEX, RGB, CIE Lab ve mağaza/dupe eşleşmesi üretir',
        () {
      final report = ColorScannerService.buildReport(
        color: const Color(0xFFA91B2B),
        category: MakeupCategory.lip,
      );

      expect(report.hexCode, '#A91B2B');
      expect(report.rgbText, 'RGB(169, 27, 43)');
      expect(report.topMatch, isNotNull);
      expect(report.topMatch!.product.brand, 'MAC');
      expect(report.topMatch!.product.shadeName, 'Ruby Woo');
      expect(report.dupeComparison, isNotNull);
      expect(report.dupeComparison!.savingsTl, greaterThan(400));
    });
  });

  testWidgets('RenkTarayiciKatmani canlı rengi gösterir ve Yüzümde Dene / Mağazada Bul tetikler',
      (WidgetTester tester) async {
    final notifier = ValueNotifier<Color>(const Color(0xFFA91B2B));
    addTearDown(notifier.dispose);

    Color? appliedColor;
    MakeupCategory? appliedCategory;
    String? storeLabel;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RenkTarayiciKatmani(
            sampledColorListenable: notifier,
            initialCategory: MakeupCategory.lip,
            onTryColorOnFace: (cat, col) {
              appliedCategory = cat;
              appliedColor = col;
            },
            onOpenStoreMatches: (cat, col, label) {
              storeLabel = label;
            },
            onClose: () {},
          ),
        ),
      ),
    );

    expect(find.text('Canlı Renk Okuyucu'), findsOneWidget);
    expect(find.text('#A91B2B'), findsOneWidget);
    expect(find.textContaining('MAC Ruby Woo'), findsOneWidget);

    await tester.tap(find.text('Mağazada Bul'));
    await tester.pump();
    expect(storeLabel, contains('#A91B2B'));

    await tester.tap(find.text('Yüzümde Dene'));
    await tester.pump();
    expect(appliedCategory, MakeupCategory.lip);
    expect(appliedColor, const Color(0xFFA91B2B));
  });
}
