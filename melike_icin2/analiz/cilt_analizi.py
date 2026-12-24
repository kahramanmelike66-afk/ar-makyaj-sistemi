from pathlib import Path
import json
import cv2
import numpy as np

kok = Path(__file__).resolve().parent.parent
gorsel_adaylari = [
    kok / "veri" / "yuz.jpg",
    kok / "yuz.jpg",
    kok / "cikti" / "yuz_kutu.jpg",
]
gorsel_yolu = next((p for p in gorsel_adaylari if p.exists()), None)

cascade_yolu = Path(cv2.data.haarcascades) / "haarcascade_frontalface_default.xml"
face_cascade = cv2.CascadeClassifier(str(cascade_yolu))

def bolge_rgb(img, x1, y1, x2, y2):
    h, w, _ = img.shape
    x1, y1 = max(0, int(x1)), max(0, int(y1))
    x2, y2 = min(w, int(x2)), min(h, int(y2))
    if x2 <= x1 or y2 <= y1:
        return None
    roi = img[y1:y2, x1:x2]
    # Çok koyu/çok parlak pikselleri kırp (gölge ve yansıma azaltma)
    gri = cv2.cvtColor(roi, cv2.COLOR_BGR2GRAY)
    maske = (gri > 35) & (gri < 235)
    if np.count_nonzero(maske) < 20:
        bgr_ort = roi.reshape(-1, 3).mean(axis=0)
    else:
        bgr_ort = roi[maske].mean(axis=0)
    rgb = [int(round(bgr_ort[2])), int(round(bgr_ort[1])), int(round(bgr_ort[0]))]
    return {"rgb": rgb, "roi": [x1, y1, x2, y2]}

if gorsel_yolu is None:
    print("HATA: veri/yuz.jpg veya cikti/yuz_kutu.jpg bulunamadı.")
else:
    img = cv2.imread(str(gorsel_yolu))
    gri = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    yuzler = face_cascade.detectMultiScale(gri, scaleFactor=1.1, minNeighbors=5, minSize=(80, 80))

    if len(yuzler) == 0:
        h, w, _ = img.shape
        fx, fy, fw, fh = int(w * 0.2), int(h * 0.15), int(w * 0.6), int(h * 0.7)
    else:
        fx, fy, fw, fh = max(yuzler, key=lambda b: b[2] * b[3])

    # Dar cilt bölgeleri: alın ortası, sol yanak, sağ yanak
    alin = bolge_rgb(img, fx + fw * 0.34, fy + fh * 0.14, fx + fw * 0.66, fy + fh * 0.28)
    sol_yanak = bolge_rgb(img, fx + fw * 0.16, fy + fh * 0.50, fx + fw * 0.36, fy + fh * 0.70)
    sag_yanak = bolge_rgb(img, fx + fw * 0.64, fy + fh * 0.50, fx + fw * 0.84, fy + fh * 0.70)

    bolgeler = {k: v for k, v in [("alin", alin), ("sol_yanak", sol_yanak), ("sag_yanak", sag_yanak)] if v is not None}
    rgb_listesi = [np.array(v["rgb"], dtype=np.float32) for v in bolgeler.values()]
    genel_rgb = np.mean(rgb_listesi, axis=0)

    # Debug için dar ROI kutularını çiz
    onizleme = img.copy()
    cv2.rectangle(onizleme, (fx, fy), (fx + fw, fy + fh), (0, 255, 0), 2)
    renkler_bgr = {"alin": (255, 200, 0), "sol_yanak": (255, 0, 200), "sag_yanak": (0, 200, 255)}
    for ad, veri in bolgeler.items():
        x1, y1, x2, y2 = veri["roi"]
        cv2.rectangle(onizleme, (x1, y1), (x2, y2), renkler_bgr.get(ad, (255, 255, 255)), 2)

    cikti_klasoru = Path("cikti")
    cikti_klasoru.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(cikti_klasoru / "cilt_roi.jpg"), onizleme)

    cikti_veri = {
        "kaynak_gorsel": str(gorsel_yolu),
        "yuz_kutusu": [int(fx), int(fy), int(fw), int(fh)],
        "bolgeler": bolgeler,
        "ortalama_rgb": {
            "r": int(round(genel_rgb[0])),
            "g": int(round(genel_rgb[1])),
            "b": int(round(genel_rgb[2])),
        },
    }
    json_yolu = cikti_klasoru / "cilt_analizi.json"
    json_yolu.write_text(json.dumps(cikti_veri, ensure_ascii=False, indent=2), encoding="utf-8")
    print("TAMAM! Hassas cilt analizi yazıldı:", json_yolu)