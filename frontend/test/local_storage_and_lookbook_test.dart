import 'package:ar_makyaj_sistemi/models/makeup_category.dart';
import 'package:ar_makyaj_sistemi/models/makeup_palette.dart';
import 'package:ar_makyaj_sistemi/models/makeup_state.dart';
import 'package:ar_makyaj_sistemi/models/saved_look_entry.dart';
import 'package:ar_makyaj_sistemi/models/shopping_list_item.dart';
import 'package:ar_makyaj_sistemi/screens/lookbook_ekrani.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('ShoppingListItem JSON serileştirme gidiş-dönüşü veriyi eksiksiz korur', () {
    const item = ShoppingListItem(
      category: MakeupCategory.lip,
      option: MakeupColorOption(
        id: 'lip_102',
        code: '102',
        name: 'Klasik Kırmızı',
        subtitle: 'Mat',
        color: Color(0xFFA91B2B),
        finish: MakeupFinish.matte,
      ),
      compatibilityScore: 91,
      compatibilityNote: 'Çok uyumlu',
    );

    final restored = ShoppingListItem.fromJson(item.toJson());
    expect(restored.uniqueKey, item.uniqueKey);
    expect(restored.category, MakeupCategory.lip);
    expect(restored.option.name, 'Klasik Kırmızı');
    expect(restored.option.color.toARGB32(), item.option.color.toARGB32());
    expect(restored.option.finish, MakeupFinish.matte);
    expect(restored.compatibilityScore, 91);
  });

  test('SavedLookEntry JSON serileştirme ve toMakeupState dönüşümü doğru çalışır', () {
    const entry = SavedLookEntry(
      id: 'look_1',
      title: 'Akşam Daveti',
      createdAtIso: '2026-12-29T12:00:00',
      skinToneLabel: 'Buğday Ten · Sıcak Alt Ton',
      seasonTitle: 'Warm Autumn · Sıcak Sonbahar',
      appliedHexCodes: {
        'Ruj': '#A91B2B',
        'Allık': '#D97B6C',
        'Kontür': '#8C6248',
        'Dudak Kalemi': '#8E1624',
      },
      contourColorValue: 0xFF8C6248,
      contourIntensity: 0.44,
      lipLinerColorValue: 0xFF8E1624,
      lipLinerIntensity: 0.56,
      lipColorValue: 0xFFA91B2B,
      lipIntensity: 0.72,
      blushColorValue: 0xFFD97B6C,
      blushIntensity: 0.50,
    );

    final restored = SavedLookEntry.fromJson(entry.toJson());
    expect(restored.id, 'look_1');
    expect(restored.title, 'Akşam Daveti');
    expect(restored.appliedHexCodes['Ruj'], '#A91B2B');
    expect(restored.contourColorValue, 0xFF8C6248);
    expect(restored.lipLinerColorValue, 0xFF8E1624);

    final state = restored.toMakeupState();
    expect(state.lipColor?.toARGB32(), 0xFFA91B2B);
    expect(state.lipIntensity, closeTo(0.72, 0.001));
    expect(state.blushColor?.toARGB32(), 0xFFD97B6C);
    expect(state.contourColor?.toARGB32(), 0xFF8C6248);
    expect(state.lipLinerColor?.toARGB32(), 0xFF8E1624);
  });

  testWidgets('LookbookEkrani kayıtlı görünümleri listeler ve Kamerada Dene tetikler',
      (WidgetTester tester) async {
    final controller = LookbookController();
    controller.add(
      const SavedLookEntry(
        id: 'look_ui_1',
        title: 'Ofis Doğal',
        createdAtIso: '2026-12-29T10:30:00',
        skinToneLabel: 'Açık Ten · Soğuk Alt Ton',
        seasonTitle: 'Cool Summer · Soğuk Yaz',
        appliedHexCodes: {'Ruj': '#AF5762'},
        lipColorValue: 0xFFAF5762,
        lipIntensity: 0.65,
      ),
    );

    MakeupState? triedState;
    await tester.pumpWidget(
      MaterialApp(
        home: LookbookEkrani(
          controller: controller,
          onKameradaDene: (s) => triedState = s,
        ),
      ),
    );

    expect(find.text('Görünümlerim (Lookbook)'), findsOneWidget);
    expect(find.text('Ofis Doğal'), findsOneWidget);
    expect(find.text('Ruj #AF5762'), findsOneWidget);

    await tester.tap(find.text('Kamerada Dene'));
    await tester.pump();
    expect(triedState?.lipColor?.toARGB32(), 0xFFAF5762);
  });
}
