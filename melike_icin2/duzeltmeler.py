import re
import cv2
import numpy as np


def yuz_cilt_maskesi(bgr):
    """Yalnizca iki yanak ve alin: goz, kas, dudak ve burun delikleri disarida."""
    cascade = cv2.CascadeClassifier(
        cv2.data.haarcascades + "haarcascade_frontalface_default.xml")
    faces = cascade.detectMultiScale(
        cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY), 1.15, 5, minSize=(80, 80))
    if len(faces) == 0:
        return None
    x, y, w, h = max(faces, key=lambda r: r[2] * r[3])
    mask = np.zeros(bgr.shape[:2], np.uint8)
    for cx, cy, rx, ry in [(0.27, 0.61, 0.10, 0.08),   # sol yanak
                           (0.73, 0.61, 0.10, 0.08),   # sag yanak
                           (0.50, 0.18, 0.17, 0.07)]:  # alin
        cv2.ellipse(mask, (int(x + w * cx), int(y + h * cy)),
                    (max(1, int(w * rx)), max(1, int(h * ry))), 0, 0, 360, 255, -1)
    l = cv2.cvtColor(bgr, cv2.COLOR_BGR2LAB)[:, :, 0]
    return ((mask > 0) & (l > 35) & (l < 230)).astype(np.uint8) * 255


# (guclu kelimeler = etkinlik, zayif kelimeler = zaman/yer ipucu)
ANAHTARLAR = {
    "gece_daveti": (["düğün", "dugun", "nişan", "nisan", "kına", "kina", "davet", "balo", "gala", "parti"],
                    ["gece", "akşam", "aksam"]),
    "ofis_mulakat": (["mülakat", "mulakat", "ofis", "sunum", "toplantı", "toplanti", "staj", "kurumsal",
                      "iş görüşme", "is gorusme"],
                     ["iş$", "işe$", "resmi$"]),
    "dis_cekim": (["piknik", "sahil", "park", "açık hava", "acik hava", "dış çekim", "dis cekim"],
                  ["gündüz", "gunduz", "güneş", "gunes", "dışarı", "disari"]),
    "ozel_cekim": (["çekim", "cekim", "fotoğraf", "fotograf", "stüdyo", "studyo", "kamera", "flaş", "video"],
                   []),
}


def ortam_bul(metin):
    """(ortam, eslesti_mi) dondurur."""
    t = (metin or "").replace("İ", "i").replace("I", "ı").lower()
    t = " ".join(re.findall(r"\w+", t))
    puan = {}
    for ortam, gruplar in ANAHTARLAR.items():
        for agirlik, kelimeler in zip((2, 1), gruplar):
            for k in kelimeler:
                # "$" = tam kelime; digerleri ek alabilir (dugun -> dugune)
                desen = r"\b" + (k[:-1] + r"\b" if k.endswith("$") else k + r"\w*")
                for m in re.finditer(desen, t):
                    if t[m.end():].split()[:1] == ["değil"]:
                        continue
                    puan[ortam] = puan.get(ortam, 0) + agirlik
    if not puan:
        return "gunluk", False
    return max(puan, key=puan.get), True
