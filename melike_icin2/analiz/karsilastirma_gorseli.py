from pathlib import Path
import cv2
import numpy as np

cikti_klasoru = Path("cikti")
sol_yolu = cikti_klasoru / "cilt_roi.jpg"
sag_yolu = cikti_klasoru / "onizleme_transfer.jpg"

if not sol_yolu.exists() or not sag_yolu.exists():
    print("HATA: cikti/cilt_roi.jpg veya cikti/onizleme_transfer.jpg eksik.")
else:
    sol = cv2.imread(str(sol_yolu))
    sag = cv2.imread(str(sag_yolu))

    hedef_yukseklik = 480

    def boyutu_ayarla(img):
        h, w, _ = img.shape
        yeni_w = max(1, int(w * (hedef_yukseklik / h)))
        return cv2.resize(img, (yeni_w, hedef_yukseklik), interpolation=cv2.INTER_AREA)

    sol_r = boyutu_ayarla(sol)
    sag_r = boyutu_ayarla(sag)

    # Ust baslik bandi ekle
    baslik_h = 42
    sol_panel = np.vstack([
        np.full((baslik_h, sol_r.shape[1], 3), (35, 35, 35), dtype=np.uint8),
        sol_r,
    ])
    sag_panel = np.vstack([
        np.full((baslik_h, sag_r.shape[1], 3), (35, 35, 35), dtype=np.uint8),
        sag_r,
    ])

    cv2.putText(sol_panel, "ROI ANALIZ", (14, 28), cv2.FONT_HERSHEY_SIMPLEX, 0.75, (255, 255, 255), 2)
    cv2.putText(sag_panel, "ONIZLEME (SEFTALI)", (14, 28), cv2.FONT_HERSHEY_SIMPLEX, 0.75, (255, 255, 255), 2)

    ayirici = np.full((sol_panel.shape[0], 12, 3), (20, 20, 20), dtype=np.uint8)
    birlesik = np.hstack([sol_panel, ayirici, sag_panel])

    cikti_yolu = cikti_klasoru / "karsilastirma.jpg"
    cv2.imwrite(str(cikti_yolu), birlesik)
    print("TAMAM! Karsilastirma gorseli yazildi:", cikti_yolu)