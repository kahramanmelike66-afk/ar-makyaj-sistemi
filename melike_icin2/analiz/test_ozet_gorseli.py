from pathlib import Path
import json
import cv2
import numpy as np

json_yolu = Path("cikti/alt_ton_test_sonuclari.json")
test_klasoru = Path("veri/test_gorseller")
cikti_yolu = Path("cikti/alt_ton_test_ozeti.jpg")

renk_kutu_rgb = {
    "seftali": (229, 152, 121),
    "şeftali": (229, 152, 121),
    "sicak mercan": (224, 112, 96),
    "sıcak mercan": (224, 112, 96),
    "altin bronz": (176, 120, 76),
    "altın bronz": (176, 120, 76),
    "murdum": (146, 68, 96),
    "mürdüm": (146, 68, 96),
    "soguk pembe": (214, 122, 152),
    "soğuk pembe": (214, 122, 152),
    "gul kurusu": (188, 122, 134),
    "yumusak gul": (212, 150, 158),
    "beji pembe": (218, 168, 154),
    "dogal bronz": (162, 112, 82),
}

tr_map = str.maketrans("çğıöşüÇĞİÖŞÜ", "cgiosuCGIOSU")


def gorsel_oku(yol: Path):
    veri = np.fromfile(str(yol), dtype=np.uint8)
    if veri.size == 0:
        return None
    return cv2.imdecode(veri, cv2.IMREAD_COLOR)


if not json_yolu.exists():
    print("HATA: cikti/alt_ton_test_sonuclari.json bulunamadi.")
else:
    kayitlar = json.loads(json_yolu.read_text(encoding="utf-8"))
    kart_w, kart_h = 260, 320
    kartlar = []

    for k in kayitlar:
        kart = np.full((kart_h, kart_w, 3), (32, 32, 32), dtype=np.uint8)
        yol = test_klasoru / k["dosya"]
        img = gorsel_oku(yol) if yol.exists() else None

        if img is not None:
            ih, iw, _ = img.shape
            olcek = min((kart_w - 20) / iw, 180 / ih)
            nw, nh = max(1, int(iw * olcek)), max(1, int(ih * olcek))
            resized = cv2.resize(img, (nw, nh), interpolation=cv2.INTER_AREA)
            ox = (kart_w - nw) // 2
            oy = 12 + (180 - nh) // 2
            kart[oy : oy + nh, ox : ox + nw] = resized

        dosya_ascii = str(k.get("dosya", "")).translate(tr_map)
        ton = str(k.get("alt_ton", "")).translate(tr_map)
        guven = k.get("guven", 0)
        yuz_ok = "YUZ:OK" if k.get("yuz_bulundu") else "YUZ:YOK"
        rgb_text = f"RGB:{k.get('r')},{k.get('g')},{k.get('b')}"

        cv2.putText(kart, f"{dosya_ascii} ({yuz_ok})", (12, 214), cv2.FONT_HERSHEY_SIMPLEX, 0.48, (240, 240, 240), 1)
        cv2.putText(kart, f"Ton:{ton} Guven:{guven}", (12, 236), cv2.FONT_HERSHEY_SIMPLEX, 0.48, (180, 235, 255), 1)
        cv2.putText(kart, rgb_text, (12, 258), cv2.FONT_HERSHEY_SIMPLEX, 0.46, (210, 210, 210), 1)

        oneriler = [x.strip().lower() for x in str(k.get("oneriler", "")).split(",") if x.strip()]
        for idx, ton_adi in enumerate(oneriler[:3]):
            rgb = renk_kutu_rgb.get(ton_adi, (150, 150, 150))
            bgr = (rgb[2], rgb[1], rgb[0])
            x1 = 12 + idx * 78
            cv2.rectangle(kart, (x1, 272), (x1 + 70, 304), bgr, -1)

        kartlar.append(kart)

    sutun = min(3, max(1, len(kartlar)))
    satir = (len(kartlar) + sutun - 1) // sutun
    tuval = np.full((satir * kart_h + 24, sutun * kart_w + 24, 3), (18, 18, 18), dtype=np.uint8)

    for i, kart in enumerate(kartlar):
        r_idx, c_idx = divmod(i, sutun)
        y1 = 12 + r_idx * kart_h
        x1 = 12 + c_idx * kart_w
        tuval[y1 : y1 + kart_h, x1 : x1 + kart_w] = kart

    cv2.imwrite(str(cikti_yolu), tuval)
    print("TAMAM! Gorsel test ozeti yazildi:", cikti_yolu)