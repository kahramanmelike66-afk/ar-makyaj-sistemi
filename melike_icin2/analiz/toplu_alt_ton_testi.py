
from pathlib import Path
import csv
import json
import cv2
import numpy as np

test_klasoru = Path("veri/test_gorseller")
cikti_klasoru = Path("cikti")
cikti_klasoru.mkdir(parents=True, exist_ok=True)

uzantilar = {".jpg", ".jpeg", ".png", ".webp"}
gorseller = sorted(
    [p for p in test_klasoru.iterdir() if p.is_file() and p.suffix.lower() in uzantilar]
) if test_klasoru.exists() else []

cascade_yolu = Path(cv2.data.haarcascades) / "haarcascade_frontalface_default.xml"
yuz_cascade = cv2.CascadeClassifier(str(cascade_yolu))


def gorsel_oku(yol: Path):
    veri = np.fromfile(str(yol), dtype=np.uint8)
    if veri.size == 0:
        return None
    return cv2.imdecode(veri, cv2.IMREAD_COLOR)


def roi_rgb_hesapla(img):
    h, w, _ = img.shape
    gri = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    yuzler = yuz_cascade.detectMultiScale(gri, scaleFactor=1.15, minNeighbors=5, minSize=(60, 60))

    if len(yuzler) > 0:
        x, y, fw, fh = max(yuzler, key=lambda box: box[2] * box[3])
        yuz_bulundu = True
    else:
        x, y, fw, fh = int(w * 0.2), int(h * 0.15), int(w * 0.6), int(h * 0.7)
        yuz_bulundu = False

    rois = [
        (int(x + fw * 0.30), int(y + fh * 0.14), int(x + fw * 0.70), int(y + fh * 0.28)),
        (int(x + fw * 0.16), int(y + fh * 0.52), int(x + fw * 0.38), int(y + fh * 0.68)),
        (int(x + fw * 0.62), int(y + fh * 0.52), int(x + fw * 0.84), int(y + fh * 0.68)),
    ]

    pikseller = []
    for x1, y1, x2, y2 in rois:
        x1, y1 = max(0, x1), max(0, y1)
        x2, y2 = min(w, x2), min(h, y2)
        if x2 <= x1 or y2 <= y1:
            continue
        parca = img[y1:y2, x1:x2]
        gri_parca = cv2.cvtColor(parca, cv2.COLOR_BGR2GRAY)
        # Asiri golge ve kırpma/parlama maskesi
        maske = (gri_parca > 40) & (gri_parca < 225)
        if np.count_nonzero(maske) < 20:
            maske = np.ones_like(gri_parca, dtype=bool)
        rgb_parca = cv2.cvtColor(parca, cv2.COLOR_BGR2RGB)[maske]
        pikseller.append(rgb_parca)

    if not pikseller:
        return False, (0.0, 0.0, 0.0), 0.0

    tum = np.vstack(pikseller).astype(np.float32)
    r, g, b = np.mean(tum, axis=0)
    parlaklik = float(np.mean(tum))
    return yuz_bulundu, (round(float(r), 1), round(float(g), 1), round(float(b), 1)), round(parlaklik, 1)


def alt_ton_sinifla(rgb, parlaklik, yuz_bulundu):
    r, g, b = rgb
    g_safe = max(g, 1.0)
    b_safe = max(b, 1.0)

    # Isik kaymasina daha az duyarli oran + fark metrikleri
    rb_oran = r / b_safe
    rg_oran = r / g_safe
    rb_fark = r - b

    # Sicak: hem kirmizi/mavi hem kirmizi/yesil belirgin yuksek
    if rb_oran >= 1.32 and rg_oran >= 1.24 and rb_fark >= 38:
        ton = "sicak"
        oneriler = ["seftali", "sicak mercan", "altin bronz"]
        sinyal = min(1.0, (rb_oran - 1.20) * 2.2)
    # Soguk: mavi/kirmizi dengesi yakin veya kirmizi/yesil dusuk
    elif rb_oran <= 1.18 or (rb_fark <= 24 and rg_oran <= 1.16):
        ton = "soguk"
        oneriler = ["murdum", "soguk pembe", "gul kurusu"]
        sinyal = min(1.0, (1.28 - rb_oran) * 2.5)
    else:
        ton = "notr"
        oneriler = ["yumusak gul", "beji pembe", "dogal bronz"]
        sinyal = 0.65

    guven = 0.45 + 0.45 * sinyal
    if not yuz_bulundu:
        guven -= 0.25
    if parlaklik > 220 or parlaklik < 65:
        guven -= 0.12

    guven = round(max(0.15, min(0.92, guven)), 2)
    return ton, guven, oneriler


if not gorseller:
    print("UYARI: veri/test_gorseller icinde test edilecek gorsel bulunamadi.")
else:
    kayitlar = []
    for yol in gorseller:
        img = gorsel_oku(yol)
        if img is None:
            kayitlar.append({
                "dosya": yol.name,
                "durum": "okunamadi",
                "yuz_bulundu": False,
                "r": None,
                "g": None,
                "b": None,
                "parlaklik": None,
                "alt_ton": "hata",
                "guven": 0.0,
                "oneriler": "",
            })
            continue

        yuz_var, rgb, parlaklik = roi_rgb_hesapla(img)
        ton, guven, oneriler = alt_ton_sinifla(rgb, parlaklik, yuz_var)
        kayitlar.append({
            "dosya": yol.name,
            "durum": "tamam",
            "yuz_bulundu": yuz_var,
            "r": rgb[0],
            "g": rgb[1],
            "b": rgb[2],
            "parlaklik": parlaklik,
            "alt_ton": ton,
            "guven": guven,
            "oneriler": ", ".join(oneriler),
        })

    csv_yolu = cikti_klasoru / "alt_ton_test_sonuclari.csv"
    json_yolu = cikti_klasoru / "alt_ton_test_sonuclari.json"

    with csv_yolu.open("w", newline="", encoding="utf-8") as f:
        yazici = csv.DictWriter(f, fieldnames=list(kayitlar[0].keys()))
        yazici.writeheader()
        yazici.writerows(kayitlar)

    json_yolu.write_text(json.dumps(kayitlar, ensure_ascii=False, indent=2), encoding="utf-8")

    print(f"TAMAM! {len(kayitlar)} gorsel test edildi -> {csv_yolu}")
    for k in kayitlar:
        print(
            f"- {k['dosya']}: yuz={k['yuz_bulundu']} | RGB=({k['r']},{k['g']},{k['b']}) "
            f"| parlaklik={k['parlaklik']} | alt_ton={k['alt_ton']} ({k['guven']})"
        )