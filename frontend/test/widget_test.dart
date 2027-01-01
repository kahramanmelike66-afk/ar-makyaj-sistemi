import 'package:ar_makyaj_sistemi/models/face_makeup_geometry.dart';
import 'package:ar_makyaj_sistemi/models/makeup_palette.dart';
import 'package:ar_makyaj_sistemi/models/makeup_state.dart';
import 'package:ar_makyaj_sistemi/models/saved_look_entry.dart';
import 'package:ar_makyaj_sistemi/models/shopping_list_item.dart';
import 'package:ar_makyaj_sistemi/screens/ana_ekran.dart';
import 'package:ar_makyaj_sistemi/screens/karsilama_ekrani.dart';
import 'package:ar_makyaj_sistemi/theme/app_theme.dart';
import 'package:ar_makyaj_sistemi/widgets/makeup_overlay_painter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('KarsilamaEkrani açılıyor ve Katalog -> Kamerada Dene akışı çalışıyor',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const KarsilamaEkrani(
          kameraOnizleme: Center(child: Text('Kamera Alanı')),
        ),
      ),
    );

    expect(find.text('AR Makyaj Sistemi'), findsOneWidget);
    expect(find.text('Canlı Makyaj Dene'), findsOneWidget);
    expect(find.textContaining('Stil Kataloğu'), findsOneWidget);
    expect(find.text('MUA Atölyesi & Bakım Tiyoları'), findsOneWidget);

    // Katalog ekranına geç
    await tester.tap(find.textContaining('Stil Kataloğu'));
    await tester.pumpAndSettle();

    expect(find.text('Kozmetik Kataloğu'), findsOneWidget);
    expect(find.text('Hazır Makyaj Stilleri'), findsOneWidget);
    expect(find.text('Kamerada Dene'), findsWidgets);

    // İlk hazır stili kamerada dene
    await tester.tap(find.text('Kamerada Dene').first);
    await tester.pumpAndSettle();

    expect(find.text('Kamera Alanı'), findsOneWidget);
    expect(find.text('Yoğunluk: %100'), findsOneWidget);
  });

  testWidgets('AnaEkran açılıyor ve yeni kategoriler + kontroller çalışıyor',
      (WidgetTester tester) async {
    globalShoppingList.clear();
    globalLookbook.clear();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const AnaEkran(
          kameraOnizleme: Center(child: Text('Kamera Alanı')),
        ),
      ),
    );

    expect(find.text('Kamera Alanı'), findsOneWidget);
    expect(find.text('Cilt tonu bekleniyor'), findsOneWidget);
    expect(find.text('Yoğunluk: %60'), findsOneWidget);
    expect(find.text('Öncesi'), findsOneWidget);
    expect(find.text('Fondöten'), findsOneWidget);
    expect(find.text('Kapatıcı'), findsOneWidget);
    expect(find.text('Kontür'), findsOneWidget);
    expect(find.text('Kaş'), findsOneWidget);

    // Yatay kategori çubuğunu kaydırıp Dudak Kalemi çipini doğrula
    final horizontalScrollables = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
    );
    await tester.scrollUntilVisible(
      find.text('Dudak Kalemi'),
      160,
      scrollable: horizontalScrollables.last,
    );
    expect(find.text('Dudak Kalemi'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Fondöten'),
      -160,
      scrollable: horizontalScrollables.last,
    );
    await tester.ensureVisible(find.text('Fondöten'));
    await tester.pumpAndSettle();

    // Fondöten seçimi
    await tester.tap(find.text('Fondöten'));
    await tester.pumpAndSettle();
    expect(find.text('Porselen'), findsOneWidget);

    // Öncesi / Sonrası geçişi
    await tester.tap(find.text('Öncesi'));
    await tester.pumpAndSettle();
    expect(find.text('Sonrası'), findsOneWidget);
    expect(find.text('Orijinal görünüm açık'), findsOneWidget);

    // Bölünmüş ayna karşılaştırması aç/kapat
    await tester.tap(find.byIcon(Icons.compare_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Çizgiyi sağa/sola kaydır'), findsOneWidget);
    expect(find.byIcon(Icons.compare_arrows_rounded), findsOneWidget);

    // Cilt tonu rozetine tıklayıp öneri kartını aç ve stili uygula
    await tester.tap(find.text('Cilt tonu bekleniyor'));
    await tester.pumpAndSettle();
    expect(find.text('Cilt Tonu Analizi & Öneri'), findsOneWidget);
    expect(find.text('Fotoğrafla Python CIE L*a*b* Analizi'), findsOneWidget);
    expect(find.textContaining('12 Mevsim Armocromia:'), findsOneWidget);
    expect(find.textContaining('AI Cilt Sağlığı:'), findsOneWidget);
    expect(find.textContaining('Kişisel Analiz Raporu'), findsOneWidget);
    final applyPresetBtn = find.textContaining('Önerilen Stili Uygula');
    await tester.ensureVisible(applyPresetBtn);
    await tester.pumpAndSettle();
    await tester.tap(applyPresetBtn);
    await tester.pumpAndSettle();
    expect(find.text('Yoğunluk: %100'), findsOneWidget);

    // Ruj kategorisine geç -> Canlı uyum rozeti, Doku Kontrolü (Mat/Parlak) ve Ekle
    final rujTab = find.text('Ruj');
    await tester.scrollUntilVisible(
      rujTab,
      160,
      scrollable: horizontalScrollables.last,
    );
    await tester.ensureVisible(rujTab);
    await tester.pumpAndSettle();
    await tester.tap(rujTab);
    await tester.pumpAndSettle();
    expect(find.text('Doku:'), findsOneWidget);
    await tester.tap(find.text('Parlak'));
    await tester.pumpAndSettle();
    expect(find.textContaining('%'), findsWidgets);
    expect(find.text('Mağaza'), findsOneWidget);
    await tester.tap(find.text('Mağaza'));
    await tester.pumpAndSettle();
    expect(find.text('RGB / HEX Mağaza Eşleştirme'), findsOneWidget);
    expect(find.text('Akıllı Muadil (Dupe) Bulucu'), findsOneWidget);
    expect(find.textContaining('Tasarruf'), findsOneWidget);
    expect(find.textContaining('Eşleşme'), findsWidgets);
    await tester.tap(find.text('Ekonomik ≤₺550'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yüzümdeki Tüm Makyaj'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Ekle'), findsOneWidget);
    await tester.tap(find.text('Ekle'));
    await tester.pumpAndSettle();
    expect(find.text('Listede'), findsOneWidget);

    // Kombin & Lokasyon danışmanını aç ve planı uygula
    await tester.tap(find.byIcon(Icons.checkroom_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Kombin & Lokasyon Uyumu'), findsOneWidget);
    final applyPlanBtn = find.text('Kombin Makyajını Yüzümde Uygula');
    await tester.ensureVisible(applyPlanBtn);
    await tester.pumpAndSettle();
    await tester.tap(applyPlanBtn);
    await tester.pumpAndSettle();

    // Kontrast Rengim & Yüz Kontrastı analizini aç ve yüzünde dene
    final contrastBtn = find.text('Kontrast Rengim');
    await tester.ensureVisible(contrastBtn);
    await tester.tap(contrastBtn);
    await tester.pumpAndSettle();
    expect(find.text('Kontrast Rengim & Yüz Kontrastı'), findsOneWidget);
    final tryContrastBtn = find.text('Kontrast Makyajını Yüzümde Dene');
    await tester.ensureVisible(tryContrastBtn);
    await tester.pumpAndSettle();
    await tester.tap(tryContrastBtn);
    await tester.pumpAndSettle();

    // MUA Teknikleri & Bakım Rehberini aç ve kapat
    final muaBtn = find.text('MUA Tiyoları');
    await tester.ensureVisible(muaBtn);
    await tester.tap(muaBtn);
    await tester.pumpAndSettle();
    expect(find.text('MUA Teknikleri & Bakım Rehberi'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // 4 Aşamalı AI Hattı (ROI -> CIE Lab -> EfficientNetB0 + Subtone -> PSGAN)
    final aiBtn = find.text('AI Hattı (4 Aşama)');
    await tester.ensureVisible(aiBtn);
    await tester.tap(aiBtn);
    await tester.pumpAndSettle();
    expect(find.text('4 Aşamalı AI Hattı'), findsOneWidget);
    final roiToggleBtn = find.textContaining('Canlı ROI Bölgesini Göster');
    await tester.ensureVisible(roiToggleBtn);
    await tester.tap(roiToggleBtn);
    await tester.pumpAndSettle();
    expect(find.text('AI Hattı · ROI Açık'), findsOneWidget);

    // Ortam Işığı Simülatörü çubuğunu aç ve Akşam moduna geç
    final lightBtn = find.text('Ortam Işığı');
    await tester.ensureVisible(lightBtn);
    await tester.tap(lightBtn);
    await tester.pumpAndSettle();
    expect(find.text('Akşam'), findsOneWidget);
    await tester.tap(find.text('Akşam'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2900K'), findsWidgets);

    // İsteğe bağlı Canlı Teknik & Akademik Metrik Şeridini aç
    final telemetryBtn = find.text('Canlı Metrikler');
    await tester.ensureVisible(telemetryBtn);
    await tester.tap(telemetryBtn);
    await tester.pumpAndSettle();
    expect(find.text('Metrikler Açık'), findsOneWidget);
    expect(find.textContaining('CIE Lab:'), findsOneWidget);
    expect(find.textContaining('3D:'), findsOneWidget);
    expect(find.textContaining('FPS'), findsWidgets);
    expect(find.textContaining('ms'), findsWidgets);

    // Yüz Şekli Analizi & Rehber sayfasını aç ve Yuvarlak Yüz profilini dene
    final shapeBtn = find.text('Yüz Şekli Analizi');
    await tester.ensureVisible(shapeBtn);
    await tester.tap(shapeBtn);
    await tester.pumpAndSettle();
    expect(find.text('Yüz Şekli Analizi & Rehber'), findsOneWidget);
    final roundChip = find.text('Yuvarlak Yüz');
    await tester.ensureVisible(roundChip);
    await tester.pumpAndSettle();
    await tester.tap(roundChip);
    await tester.pumpAndSettle();
    final tryBlushBtn = find.textContaining('Allık Konumunu Kamerada Dene');
    await tester.ensureVisible(tryBlushBtn);
    await tester.pumpAndSettle();
    await tester.tap(tryBlushBtn);
    await tester.pumpAndSettle();
    expect(find.text('Yuvarlak Yüz · Rehber'), findsOneWidget);

    // 3D 468 Nokta & Mimik panelini aç ve 3D Mesh görünümünü etkinleştir
    final meshBtn = find.text('3D 468 · Mimik');
    await tester.ensureVisible(meshBtn);
    await tester.tap(meshBtn);
    await tester.pumpAndSettle();
    expect(find.text('3D Face Mesh (468 Nokta) & Mimik'), findsOneWidget);
    final toggleMeshBtn = find.textContaining('3D 468 Nokta Mesh');
    await tester.ensureVisible(toggleMeshBtn);
    await tester.pumpAndSettle();
    await tester.tap(toggleMeshBtn);
    await tester.pumpAndSettle();

    // PSGAN Makyaj Transferi panelini aç ve makyajı yüzüme transfer et
    final psganBtn = find.text('PSGAN Transfer');
    await tester.ensureVisible(psganBtn);
    await tester.tap(psganBtn);
    await tester.pumpAndSettle();
    expect(find.text('PSGAN Makyaj Transferi'), findsOneWidget);
    final transferBtn = find.text('PSGAN Makyajını Yüzüme Transfer Et');
    await tester.ensureVisible(transferBtn);
    await tester.pumpAndSettle();
    await tester.tap(transferBtn);
    await tester.pumpAndSettle();
    expect(find.text('PSGAN Aktif'), findsOneWidget);

    // Canlı Renk Okuyucu (Renk Tara) aç ve taranan rengi yüzümde dene
    final scanBtn = find.text('Renk Tara');
    await tester.ensureVisible(scanBtn);
    await tester.tap(scanBtn);
    await tester.pumpAndSettle();
    expect(find.text('Canlı Renk Okuyucu'), findsOneWidget);
    await tester.tap(find.text('Yüzümde Dene'));
    await tester.pumpAndSettle();
    expect(find.text('Canlı Renk Okuyucu'), findsNothing);
    expect(find.textContaining('Taranan #'), findsWidgets);
    expect(find.text('Mağaza'), findsOneWidget);

    // Lookbook: Fotoğraf Çek butonu görünümü globalLookbook'a kaydeder
    final captureBtn = find.text('Fotoğraf Çek');
    await tester.ensureVisible(captureBtn);
    await tester.tap(captureBtn);
    await tester.pumpAndSettle();
    expect(globalLookbook.count, greaterThanOrEqualTo(1));

    // Temizle butonu
    await tester.tap(find.text('Temizle'));
    await tester.pumpAndSettle();
    expect(find.text('Temizle'), findsNothing);
  });

  testWidgets('MakeupOverlayPainter tüm 8 katmanı (Kontür ve Dudak Kalemi dahil) hatasız çizer',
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
      leftEyebrowTop: [Offset(90, 130), Offset(110, 124), Offset(130, 130)],
      leftEyebrowBottom: [Offset(92, 138), Offset(110, 132), Offset(128, 138)],
      rightEyebrowTop: [Offset(170, 130), Offset(190, 124), Offset(210, 130)],
      rightEyebrowBottom: [Offset(172, 138), Offset(190, 132), Offset(208, 138)],
      leftCheekCenter: Offset(102, 210),
      rightCheekCenter: Offset(198, 210),
      leftEyeOpenProb: 0.1,
      rightEyeOpenProb: 0.9,
    );

    final state = const MakeupState()
        .applyPreset(MakeupCatalog.presets[2]) // Gece Şıklığı (7 katman aktif)
        .copyWith(showFaceGuides: true, splitCompareMode: true);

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
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
