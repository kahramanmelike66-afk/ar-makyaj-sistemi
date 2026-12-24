# AR Makyaj Sistemi (Android)

Android için Flutter, `camera` ve Google ML Kit Face Detection (`google_mlkit_face_detection`) kullanılarak geliştirilen gerçek zamanlı Artırılmış Gerçeklik (AR) Makyaj Sistemi bitirme projesi.

## Özellikler

- **Gerçek Zamanlı Yüz Algılama ve Kontur Takibi:** Google ML Kit yüz konturları (`upperLip`, `lowerLip`, `leftEye`, `rightEye`, `eyebrowBottom`, `cheek`) ile canlı kamera akışı üzerinde yüz takibi.
- **Canlı AR Makyaj Uygulaması:**
  - **Ruj:** Üst ve alt dudak konturlarına yumuşak geçişli ve doğal doku koruyan çok katmanlı uygulama.
  - **Allık:** Yanak kontur/landmark merkezlerine yüz genişliğine orantılı radyal degrade allık.
  - **Göz Farı:** Üst göz kapağı ile kaş altı arasındaki göz kapağı bölgesine yumuşak far geçişi.
  - **Hazır Stiller:** Doğal, Romantik Gül, Gece Şıklığı ve Sıcak Bronz kombinasyonları.
- **Cilt Tonu Analizi:** Kamera karesindeki yanak piksellerinden gerçek zamanlı cilt derinliği ve alt ton tahmini.
- **Öncesi / Sonrası Karşılaştırması:** Tek dokunuşla orijinal ve makyajlı görünüm arasında geçiş.
- **Yüz Kontur Kılavuzu & Ön/Arka Kamera:** Sunum ve test için isteğe bağlı yüz kontur çizgileri ile kamera yönü değiştirme.

## Klasör Yapısı

```text
lib/
├── main.dart
├── models/
│   ├── face_makeup_geometry.dart
│   ├── makeup_category.dart
│   ├── makeup_palette.dart
│   └── makeup_state.dart
├── screens/
│   └── ana_ekran.dart
├── services/
│   ├── camera_image_converter.dart
│   ├── face_detection_service.dart
│   └── skin_tone_analyzer.dart
└── widgets/
    ├── android_kamera_onizleme.dart
    ├── makeup_overlay_painter.dart
    ├── makyaj_kontrol_paneli.dart
    └── ust_bilgi_cubugu.dart
```

## Çalıştırma ve Test

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```
