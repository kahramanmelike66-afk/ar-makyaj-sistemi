import json
from pathlib import Path
import cv2
import numpy as np


def _yuz_cilt_maskesi(bgr: np.ndarray) -> np.ndarray | None:
    cascade = cv2.CascadeClassifier(
        cv2.data.haarcascades + "haarcascade_frontalface_default.xml"
    )
    gray = cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY)
    faces = cascade.detectMultiScale(gray, 1.15, 5, minSize=(80, 80))
    if len(faces) == 0:
        return None

    x, y, w, h = max(faces, key=lambda r: r[2] * r[3])
    mask = np.zeros(bgr.shape[:2], dtype=np.uint8)
    cv2.ellipse(
        mask,
        (x + w // 2, int(y + h * 0.56)),
        (max(1, int(w * 0.32)), max(1, int(h * 0.34))),
        0, 0, 360, 255, -1,
    )

    lab = cv2.cvtColor(bgr, cv2.COLOR_BGR2LAB)
    l_ch = lab[:, :, 0]
    temiz = (mask > 0) & (l_ch > 35) & (l_ch < 230)
    return temiz.astype(np.uint8) * 255


def cielab_iyilestir(bgr: np.ndarray, clahe_aktif: bool = True) -> dict:
    mask = _yuz_cilt_maskesi(bgr)
    if mask is None or int(np.sum(mask > 0)) < 500:
        return {"ok": False, "sebep": "yuz_veya_maske_yetersiz"}

    lab = cv2.cvtColor(bgr, cv2.COLOR_BGR2LAB).astype(np.float32)
    l_m = lab[:, :, 0][mask > 0]
    a_m = lab[:, :, 1][mask > 0] - 128.0
    b_m = lab[:, :, 2][mask > 0] - 128.0

    ham_a, ham_b = float(np.mean(a_m)), float(np.mean(b_m))

    hedef_a, hedef_b = 10.0, 14.0
    kayma_a = float(np.clip((hedef_a - ham_a) * 0.22, -6.0, 6.0))
    kayma_b = float(np.clip((hedef_b - ham_b) * 0.22, -6.0, 6.0))

    lab_yeni = lab.copy()
    if clahe_aktif:
        clahe = cv2.createCLAHE(clipLimit=1.15, tileGridSize=(8, 8))
        l_duz = clahe.apply(lab[:, :, 0].astype(np.uint8)).astype(np.float32)
        lab_yeni[:, :, 0] = lab[:, :, 0] * 0.85 + l_duz * 0.15

    lab_yeni[:, :, 1] = np.clip(lab[:, :, 1] + kayma_a, 0, 255)
    lab_yeni[:, :, 2] = np.clip(lab[:, :, 2] + kayma_b, 0, 255)

    yeni_l = float(np.mean(lab_yeni[:, :, 0][mask > 0]))
    yeni_a = float(np.mean(lab_yeni[:, :, 1][mask > 0]) - 128.0)
    yeni_b = float(np.mean(lab_yeni[:, :, 2][mask > 0]) - 128.0)
    fark = ham_b - ham_a

    if abs(fark) < 2.5:
        alt_ton = "notr"
    elif fark >= 2.5 and ham_b > 11.0:
        alt_ton = "sicak"
    elif fark <= -2.5 and ham_a > 9.0:
        alt_ton = "soguk"
    else:
        alt_ton = "kararsiz"

    bgr_yeni = cv2.cvtColor(lab_yeni.astype(np.uint8), cv2.COLOR_LAB2BGR)
    ikili = np.hstack([bgr, bgr_yeni])

    bant = np.zeros((56, ikili.shape[1], 3), dtype=np.uint8)
    once_str = f"ONCE  L:{np.mean(l_m):.1f}  a:{ham_a:.1f}  b:{ham_b:.1f}"
    sonra_str = f"SONRA L:{yeni_l:.1f}  a:{yeni_a:.1f}  b:{yeni_b:.1f}  |  {alt_ton}"

    scale = 0.48
    (w_once, _), _ = cv2.getTextSize(once_str, cv2.FONT_HERSHEY_SIMPLEX, scale, 1)
    (w_sonra, _), _ = cv2.getTextSize(sonra_str, cv2.FONT_HERSHEY_SIMPLEX, scale, 1)

    if w_once + w_sonra + 48 <= ikili.shape[1]:
        cv2.putText(
            bant, once_str, (12, 34),
            cv2.FONT_HERSHEY_SIMPLEX, scale, (220, 220, 220), 1, cv2.LINE_AA,
        )
        cv2.putText(
            bant, sonra_str, (bgr.shape[1] + 12, 34),
            cv2.FONT_HERSHEY_SIMPLEX, scale, (140, 235, 180), 1, cv2.LINE_AA,
        )
    else:
        cv2.putText(
            bant, once_str, (12, 22),
            cv2.FONT_HERSHEY_SIMPLEX, 0.44, (220, 220, 220), 1, cv2.LINE_AA,
        )
        cv2.putText(
            bant, sonra_str, (12, 46),
            cv2.FONT_HERSHEY_SIMPLEX, 0.44, (140, 235, 180), 1, cv2.LINE_AA,
        )

    return {
        "ok": True,
        "alt_ton": alt_ton,
        "once": {"L": round(float(np.mean(l_m)), 1), "a": round(ham_a, 1), "b": round(ham_b, 1)},
        "sonra": {"L": round(yeni_l, 1), "a": round(yeni_a, 1), "b": round(yeni_b, 1)},
        "goruntu_bgr": np.vstack([ikili, bant]),
    }


if __name__ == "__main__":
    kok = Path(__file__).resolve().parent
    klasor = kok / "veri" / "test_gorseller"
    cikti_klasoru = kok / "cikti" / "cielab_karsilastirma"
    cikti_klasoru.mkdir(parents=True, exist_ok=True)

    uzantilar = {".jpg", ".jpeg", ".png", ".webp"}
    dosyalar = sorted(
        p for p in klasor.glob("*") if p.is_file() and p.suffix.lower() in uzantilar
    )

    if not dosyalar:
        print("veri/test_gorseller icinde gorsel bulunamadi.")
    else:
        rapor = []
        for dosya in dosyalar:
            veri = np.fromfile(str(dosya), dtype=np.uint8)
            img = cv2.imdecode(veri, cv2.IMREAD_COLOR)

            if img is None:
                print(f"[HATA] Okunamadi: {dosya.name}")
                rapor.append({"dosya": dosya.name, "ok": False, "sebep": "okunamadi"})
                continue

            sonuc = cielab_iyilestir(img, clahe_aktif=True)
            kayit = {
                "dosya": dosya.name,
                "ok": sonuc.get("ok", False),
                "alt_ton": sonuc.get("alt_ton"),
                "once": sonuc.get("once"),
                "sonra": sonuc.get("sonra"),
                "sebep": sonuc.get("sebep"),
            }

            if sonuc.get("ok") and "goruntu_bgr" in sonuc:
                out_path = cikti_klasoru / f"{dosya.stem}_cielab.jpg"
                ok_enc, buf = cv2.imencode(".jpg", sonuc["goruntu_bgr"])
                if ok_enc:
                    buf.tofile(str(out_path))
                    kayit["cikti"] = out_path.name

            rapor.append(kayit)
            print(
                f"{dosya.name} -> ok={kayit['ok']} | alt_ton={kayit['alt_ton']} "
                f"| once={kayit['once']} | sonra={kayit['sonra']}"
            )

        ozet_yolu = kok / "cikti" / "cielab_ozet.json"
        ozet_yolu.write_text(
            json.dumps(rapor, ensure_ascii=False, indent=2), encoding="utf-8"
        )
        print(f"Bitti. Toplam {len(dosyalar)} dosya islendi. Ozet: {ozet_yolu}")