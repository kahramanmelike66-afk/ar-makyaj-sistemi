from pathlib import Path
from datetime import datetime
import json

cikti_klasoru = Path("cikti")
cilt_yolu = cikti_klasoru / "cilt_analizi.json"
alt_ton_yolu = cikti_klasoru / "alt_ton_analizi.json"
palet_yolu = cikti_klasoru / "renk_paleti.jpg"
roi_yolu = cikti_klasoru / "cilt_roi.jpg"
onizleme_yolu = cikti_klasoru / "onizleme_transfer.jpg"
karsilastirma_yolu = cikti_klasoru / "karsilastirma.jpg"

if not cilt_yolu.exists() or not alt_ton_yolu.exists():
    print("HATA: cilt_analizi.json veya alt_ton_analizi.json eksik.")
else:
    cilt_veri = json.loads(cilt_yolu.read_text(encoding="utf-8"))
    alt_ton_veri = json.loads(alt_ton_yolu.read_text(encoding="utf-8"))

    alt_ton_degeri = (
        alt_ton_veri.get("alt_ton")
        or alt_ton_veri.get("tahmin")
        or alt_ton_veri.get("alt_ton_tahmini")
        or alt_ton_veri.get("ton")
        or alt_ton_veri.get("sonuc")
        or "belirtilmemis"
    )

    if alt_ton_degeri == "belirtilmemis":
        oneriler_metin = " ".join(alt_ton_veri.get("onerilen_tonlar", [])).lower()
        if any(k in oneriler_metin for k in ("şeftali", "seftali", "mercan", "bronz", "kiremit")):
            alt_ton_degeri = "sıcak (önerilen tonlardan)"
        elif any(k in oneriler_metin for k in ("mürdüm", "murdum", "soğuk pembe", "soguk pembe")):
            alt_ton_degeri = "soğuk (önerilen tonlardan)"

    bolgeler = cilt_veri.get("bolgeler", {})
    bolge_ozeti = {
        ad: {"rgb": veri.get("rgb"), "roi": veri.get("roi")}
        for ad, veri in bolgeler.items()
    }

    ozet = {
        "olusturulma_zamani": datetime.now().isoformat(timespec="seconds"),
        "kaynak_gorsel": cilt_veri.get("kaynak_gorsel"),
        "yuz_kutusu": cilt_veri.get("yuz_kutusu"),
        "ortalama_rgb": cilt_veri.get("ortalama_rgb"),
        "roi_bolgeleri": bolge_ozeti,
        "alt_ton": alt_ton_degeri,
        "onerilen_tonlar": alt_ton_veri.get("onerilen_tonlar", []),
        "dosyalar": {
            "cilt_roi": str(roi_yolu) if roi_yolu.exists() else None,
            "onizleme_transfer": str(onizleme_yolu) if onizleme_yolu.exists() else None,
            "karsilastirma": str(karsilastirma_yolu) if karsilastirma_yolu.exists() else None,
            "renk_paleti": str(palet_yolu) if palet_yolu.exists() else None,
            "cilt_analizi_json": str(cilt_yolu),
            "alt_ton_analizi_json": str(alt_ton_yolu),
        },
    }

    json_cikti = cikti_klasoru / "rapor_ozeti.json"
    txt_cikti = cikti_klasoru / "rapor_ozeti.txt"

    json_cikti.write_text(json.dumps(ozet, ensure_ascii=False, indent=2), encoding="utf-8")

    ton_satirlari = ", ".join(ozet["onerilen_tonlar"]) if ozet["onerilen_tonlar"] else "yok"
    rgb = ozet["ortalama_rgb"]
    metin = (
        "MAKYAJ AI - ANALIZ RAPOR OZETI\n"
        f"Tarih: {ozet['olusturulma_zamani']}\n"
        f"Kaynak Gorsel: {ozet['kaynak_gorsel']}\n"
        f"Ortalama RGB (Alin + Yanak ROI): {rgb}\n"
        f"Tahmini Alt Ton: {ozet['alt_ton']}\n"
        f"Onerilen Tonlar: {ton_satirlari}\n"
        f"ROI Gorseli: {ozet['dosyalar']['cilt_roi']}\n"
        f"Onizleme Gorseli: {ozet['dosyalar']['onizleme_transfer']}\n"
        f"Karsilastirma Gorseli: {ozet['dosyalar']['karsilastirma']}\n"
        f"Palet Gorseli: {ozet['dosyalar']['renk_paleti']}\n"
    )
    txt_cikti.write_text(metin, encoding="utf-8")

    print("TAMAM! Rapor ozeti yazildi:", json_cikti, "ve", txt_cikti)