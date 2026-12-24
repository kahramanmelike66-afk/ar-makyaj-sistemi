from pathlib import Path
import json
import cv2
import numpy as np

# Görselin bulunduğu yeri bul (önce veri/yuz.jpg, yoksa iç içe yapıdaki yolu dener)
kok = Path(__file__).resolve().parent.parent
aday_yollar = [
    kok / "veri" / "yuz.jpg",
    kok / "yuz.jpg",
    kok / "cikti" / "yuz_kutu.jpg",
]

gorsel_yolu = next((p for p in aday_yollar if p.exists()), None)

if gorsel_yolu is None:
    print("HATA: yuz.jpg bulunamadı.")
else:
    img = cv2.imread(str(gorsel_yolu))
    if img is None:
        print(f"HATA: Görsel okunamadı -> {gorsel_yolu}")
    else:
        yukseklik, genislik, _ = img.shape
        # OpenCV BGR döndürür, RGB ortalamasını alıyoruz
        ortalama_bgr = img.mean(axis=(0, 1))
        ortalama_rgb = [
            round(float(ortalama_bgr[2]), 1),
            round(float(ortalama_bgr[1]), 1),
            round(float(ortalama_bgr[0]), 1),
        ]

        cikti_klasoru = Path("cikti")
        cikti_klasoru.mkdir(parents=True, exist_ok=True)

        sonuc = {
            "dosya": str(gorsel_yolu),
            "genislik": int(genislik),
            "yukseklik": int(yukseklik),
            "ortalama_rgb": ortalama_rgb,
        }

        cikti_dosyasi = cikti_klasoru / "test_sonuc.json"
        cikti_dosyasi.write_text(
            json.dumps(sonuc, ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        print("TAMAM! JSON yazıldı:", cikti_dosyasi)