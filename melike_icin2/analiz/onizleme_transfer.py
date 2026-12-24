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
cilt_yolu = Path("cikti/cilt_analizi.json")
alt_ton_yolu = Path("cikti/alt_ton_analizi.json")

ton_rgb_map = {
    "toz pembe": (214, 164, 168),
    "şeftali": (229, 152, 121),
    "seftali": (229, 152, 121),
    "sicak mercan": (224, 112, 96),
    "sıcak mercan": (224, 112, 96),
    "altin bronz": (176, 120, 76),
    "altın bronz": (176, 120, 76),
    "mürdüm": (146, 68, 96),
    "murdum": (146, 68, 96),
    "soğuk pembe": (214, 122, 152),
    "soguk pembe": (214, 122, 152),
}

if gorsel_yolu is None:
    print("HATA: veri/yuz.jpg veya cikti/yuz_kutu.jpg bulunamadi.")
else:
    img = cv2.imread(str(gorsel_yolu))
    h, w, _ = img.shape

    # En fazla 720px genislige cek (CPU dostu tek kare onizleme)
    if w > 720:
        olcek = 720 / w
        img = cv2.resize(img, (720, int(h * olcek)), interpolation=cv2.INTER_AREA)
        h, w, _ = img.shape

    cilt_veri = json.loads(cilt_yolu.read_text(encoding="utf-8")) if cilt_yolu.exists() else {}
    alt_ton_veri = json.loads(alt_ton_yolu.read_text(encoding="utf-8")) if alt_ton_yolu.exists() else {}

    yuz_kutusu = cilt_veri.get("yuz_kutusu")
    if yuz_kutusu and len(yuz_kutusu) == 4:
        # Kaynak boyut farki varsa orantila
        kaynak_img = cv2.imread(str(gorsel_yolu))
        kh, kw, _ = kaynak_img.shape
        sx, sy = w / kw, h / kh
        fx = int(yuz_kutusu[0] * sx)
        fy = int(yuz_kutusu[1] * sy)
        fw = int(yuz_kutusu[2] * sx)
        fh = int(yuz_kutusu[3] * sy)
    else:
        fx, fy, fw, fh = int(w * 0.2), int(h * 0.15), int(w * 0.6), int(h * 0.7)

    oneriler = alt_ton_veri.get("onerilen_tonlar", [])
    secilen_ton = oneriler[0].lower() if oneriler else "şeftali"
    rgb = ton_rgb_map.get(secilen_ton, (229, 152, 121))
    bgr_renk = np.full_like(img, (rgb[2], rgb[1], rgb[0]), dtype=np.uint8)

    maske = np.zeros((h, w), dtype=np.float32)

    # Sol ve sag yanak allik maskesi (yumusak elips)
    sol_merkez = (int(fx + fw * 0.26), int(fy + fh * 0.60))
    sag_merkez = (int(fx + fw * 0.74), int(fy + fh * 0.60))
    yanak_eksen = (max(8, int(fw * 0.11)), max(8, int(fh * 0.09)))
    cv2.ellipse(maske, sol_merkez, yanak_eksen, 0, 0, 360, 0.22, -1)
    cv2.ellipse(maske, sag_merkez, yanak_eksen, 0, 0, 360, 0.22, -1)

    # Hafif dudak tonu maskesi
    dudak_merkez = (int(fx + fw * 0.50), int(fy + fh * 0.80))
    dudak_eksen = (max(10, int(fw * 0.13)), max(5, int(fh * 0.045)))
    cv2.ellipse(maske, dudak_merkez, dudak_eksen, 0, 0, 360, 0.18, -1)

    bulanik_k = max(15, (int(min(w, h) * 0.08) | 1))
    maske = cv2.GaussianBlur(maske, (bulanik_k, bulanik_k), 0)
    maske_3 = np.repeat(maske[:, :, None], 3, axis=2)

    onizleme = img.astype(np.float32) * (1.0 - maske_3) + bgr_renk.astype(np.float32) * maske_3
    onizleme = np.clip(onizleme, 0, 255).astype(np.uint8)

    cikti_klasoru = Path("cikti")
    cikti_klasoru.mkdir(parents=True, exist_ok=True)
    cikti_yolu = cikti_klasoru / "onizleme_transfer.jpg"
    cv2.imwrite(str(cikti_yolu), onizleme)
    print(f"TAMAM! Hafif onizleme yazildi ({secilen_ton}):", cikti_yolu)