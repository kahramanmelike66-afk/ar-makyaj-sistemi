# AR Makyaj Sistemi — Python Backend (`melike_icin2` + FastAPI)

Bu klasör, görüntü işleme / CIE L*a*b* / MediaPipe 3D Face Mesh / Türkçe ortam öneri motorunu ve Flutter uygulamasına bağlanan **FastAPI REST API** sunucusunu içerir.

## Kurulum & Çalıştırma

```bash
cd backend
pip install -r requirements.txt
uvicorn api:app --host 0.0.0.0 --port 8000 --reload
```

Sunucu açıldığında:
- Sağlık kontrolü: `GET http://localhost:8000/api/health`
- İnteraktif API dokümantasyonu (Swagger): `http://localhost:8000/docs`
- Türkçe ortam/etkinlik önerisi: `POST http://localhost:8000/api/recommend`
- CIE L*a*b* + alt ton analizi: `POST http://localhost:8000/api/analyze-cielab`

> Android emülatördeki Flutter uygulaması bilgisayarındaki bu sunucuya varsayılan olarak `http://10.0.2.2:8000` adresinden bağlanır.

## Toplu Pipeline (Komut Satırı)

```bash
python calistir.py
```
