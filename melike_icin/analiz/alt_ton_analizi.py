from pathlib import Path
import json

girdi_yolu = Path("cikti/cilt_analizi.json")

if not girdi_yolu.exists():
    print("HATA: cikti/cilt_analizi.json bulunamadı.")
else:
    veri = json.loads(girdi_yolu.read_text(encoding="utf-8"))
    rgb = veri.get("yuz_ici_ortalama_rgb")

    if not rgb or len(rgb) != 3:
        print("HATA: yuz_ici_ortalama_rgb verisi eksik.")
    else:
        r, g, b = [float(x) for x in rgb]
        fark = r - b

        if fark > 15:
            alt_ton = "warm"
            oneriler = ["şeftali", "sıcak mercan", "altın bronz"]
        elif fark < -15:
            alt_ton = "cool"
            oneriler = ["gül kurusu", "mürdüm", "soğuk pembe"]
        else:
            alt_ton = "neutral"
            oneriler = ["toz pembe", "yumuşak kiremit", "doğal bej"]

        cikti_veri = {
            "kaynak_dosya": str(girdi_yolu),
            "yuz_ici_ortalama_rgb": [r, g, b],
            "r_eksi_b": round(fark, 1),
            "tahmini_alt_ton": alt_ton,
            "onerilen_tonlar": oneriler,
        }

        cikti_yolu = Path("cikti/alt_ton_analizi.json")
        cikti_yolu.write_text(
            json.dumps(cikti_veri, ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        print("TAMAM! Alt ton JSON yazıldı:", cikti_yolu)