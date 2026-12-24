import json
import sys
from pathlib import Path

import cv2
import numpy as np

# proje kokundeki dosyalari bulabilmek icin
sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import cielab_iyilestirme as cielab
from duzeltmeler import yuz_cilt_maskesi

cielab._yuz_cilt_maskesi = yuz_cilt_maskesi

TONLAR = {
    "sicak": ["şeftali", "sıcak mercan", "altın bronz"],
    "soguk": ["mürdüm", "soğuk pembe", "gül kurusu"],
    "notr": ["toz pembe", "yumuşak kiremit", "doğal bej"],
    "kararsiz": ["toz pembe", "doğal bej"],
}

kok = Path(__file__).resolve().parent.parent
gorsel_adaylari = [
    kok / "veri" / "yuz.jpg",
    kok / "yuz.jpg",
    kok / "cikti" / "yuz_kutu.jpg",
]
gorsel = next((p for p in gorsel_adaylari if p.exists()), None)
if gorsel is None:
    sys.exit("HATA: yuz.jpg veya veri/yuz.jpg bulunamadi.")
img = cv2.imdecode(np.fromfile(str(gorsel), dtype=np.uint8), cv2.IMREAD_COLOR)
sonuc = cielab.cielab_iyilestir(img)
if not sonuc["ok"]:
    sys.exit(f"HATA: {sonuc['sebep']}")

veri = {
    "kaynak_dosya": str(gorsel),
    "alt_ton": sonuc["alt_ton"],
    "lab_degerleri": sonuc["once"],
    "onerilen_tonlar": TONLAR[sonuc["alt_ton"]],
}
Path("cikti").mkdir(exist_ok=True)
Path("cikti/alt_ton_analizi.json").write_text(
    json.dumps(veri, ensure_ascii=False, indent=2), encoding="utf-8")
print("TAMAM! Alt ton:", veri["alt_ton"])
