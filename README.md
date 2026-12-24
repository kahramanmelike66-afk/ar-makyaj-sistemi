# AR Makyaj Sistemi — Bitirme Projesi

Gerçek zamanlı artırılmış gerçeklik (AR) makyaj deneme, **CIE L*a*b*** insan gözü renk kalibrasyonu, **4 Aşamalı AI Hattı (ROI → CIE Lab → EfficientNetB0 + Subtone → PSGAN)**, **4 Mevsim Renk Analizi**, **Kombin & Lokasyon Öneri Motoru** ve **40+ Markalı RGB/HEX Mağaza & Muadil (Dupe) Eşleştirme** sistemi.

## Klasör Yapısı

- `frontend/` — Android Flutter AR Makyaj Uygulaması (Old Money tasarım, canlı 3D takip, 75+ test)
- `backend/` — Python AI & Görüntü İşleme Motoru (`cielab_iyilestirme.py`, `ortam_onerici.py`, `mesh_ve_aktarim.py`) + **FastAPI REST API (`api.py`)**

## Hızlı Çalıştırma

### 1) Backend (Python FastAPI)
```bash
cd backend
pip install -r requirements.txt
uvicorn api:app --host 0.0.0.0 --port 8000 --reload
```

### 2) Frontend (Flutter Android)
```bash
cd frontend
flutter pub get
flutter test
flutter run --release
```

> Flutter uygulaması `backend/api.py` çalışıyorsa (`http://10.0.2.2:8000`) doğrudan Python backend ile haberleşir; sunucu kapalıysa aynı algoritma kurallarıyla çevrimdışı (offline) yedek modda kesintisiz çalışmaya devam eder.
