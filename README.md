# AR Makyaj Sistemi — Bitirme Projesi

Gerçek zamanlı artırılmış gerçeklik (AR) makyaj deneme, **CIE L*a*b*** insan gözü renk kalibrasyonu, **4 Aşamalı AI Hattı (ROI → CIE Lab → EfficientNetB0 + Subtone → PSGAN)**, **4 Mevsim Renk Analizi**, **Kombin & Lokasyon Öneri Motoru** ve **40+ Markalı RGB/HEX Mağaza & Muadil (Dupe) Eşleştirme** sistemi.

## Klasör Yapısı

- rontend/ — Android Flutter AR Makyaj Uygulaması (72/72 birim & widget testi)
- ackend/ — Backend API ve yapay zeka servisleri

## Frontend Kurulumu

`ash
cd frontend
flutter pub get
flutter test
flutter run --release
`

## Ekip Çalışma Akışı (Git)

- Frontend geliştirmeleri: rontend dalı (rontend/ klasörü)
- Backend geliştirmeleri: ackend dalı (ackend/ klasörü)
