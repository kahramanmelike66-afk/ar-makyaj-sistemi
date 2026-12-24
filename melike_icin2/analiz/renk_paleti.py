from pathlib import Path
import json
import cv2
import numpy as np

girdi_yolu = Path("cikti/alt_ton_analizi.json")

renk_sozlugu_rgb = {
    "şeftali": (245, 180, 140),
    "sıcak mercan": (235, 118, 92),
    "altın bronz": (196, 148, 86),
    "gül kurusu": (196, 128, 138),
    "mürdüm": (128, 58, 96),
    "soğuk pembe": (224, 152, 178),
    "toz pembe": (214, 164, 168),
    "yumuşak kiremit": (198, 112, 96),
    "doğal bej": (212, 182, 154),
}

etiket_sozlugu = {
    "şeftali": "seftali",
    "sıcak mercan": "sicak mercan",
    "altın bronz": "altin bronz",
    "gül kurusu": "gul kurusu",
    "mürdüm": "murdum",
    "soğuk pembe": "soguk pembe",
    "toz pembe": "toz pembe",
    "yumuşak kiremit": "yumusak kiremit",
    "doğal bej": "dogal bej",
}

if not girdi_yolu.exists():
    print("HATA: cikti/alt_ton_analizi.json bulunamadı.")
else:
    veri = json.loads(girdi_yolu.read_text(encoding="utf-8"))
    tonlar = veri.get("onerilen_tonlar", [])

    if not tonlar:
        print("HATA: onerilen_tonlar boş.")
    else:
        blok_genislik = 260
        yukseklik = 240
        palet = np.zeros((yukseklik, blok_genislik * len(tonlar), 3), dtype=np.uint8)

        for i, ton in enumerate(tonlar):
            rgb = renk_sozlugu_rgb.get(ton.lower(), (180, 180, 180))
            bgr = (rgb[2], rgb[1], rgb[0])
            x1 = i * blok_genislik
            x2 = x1 + blok_genislik
            palet[:, x1:x2] = bgr

            cv2.rectangle(palet, (x1, yukseklik - 52), (x2, yukseklik), (28, 28, 28), -1)
            etiket = etiket_sozlugu.get(ton.lower(), ton.encode("ascii", "ignore").decode())
            cv2.putText(
                palet,
                etiket,
                (x1 + 14, yukseklik - 18),
                cv2.FONT_HERSHEY_SIMPLEX,
                0.7,
                (255, 255, 255),
                2,
                cv2.LINE_AA,
            )

        cikti_klasoru = Path("cikti")
        cikti_klasoru.mkdir(parents=True, exist_ok=True)
        cikti_yolu = cikti_klasoru / "renk_paleti.jpg"
        cv2.imwrite(str(cikti_yolu), palet)
        print("TAMAM! Renk paleti yazıldı:", cikti_yolu)