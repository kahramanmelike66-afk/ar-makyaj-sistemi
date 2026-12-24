from pathlib import Path
import cv2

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
    gri = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    cascade = cv2.CascadeClassifier(
        cv2.data.haarcascades + "haarcascade_frontalface_default.xml"
    )
    yuzler = cascade.detectMultiScale(gri, scaleFactor=1.1, minNeighbors=5)

    for (x, y, w, h) in yuzler:
        cv2.rectangle(img, (x, y), (x + w, y + h), (0, 255, 0), 2)

    cikti_yolu = Path("cikti/yuz_kutu.jpg")
    cikti_yolu.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(cikti_yolu), img)
    print(f"TAMAM! Bulunan yüz sayısı: {len(yuzler)} -> {cikti_yolu}")