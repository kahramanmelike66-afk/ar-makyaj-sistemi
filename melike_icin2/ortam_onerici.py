import json
import re
from pathlib import Path

ANAHTARLAR = {
    "gece_daveti": (
        ["düğün", "dugun", "nişan", "nisan", "kına", "kina", "davet", "balo", "gala", "parti"],
        ["gece", "akşam", "aksam"],
    ),
    "ofis_mulakat": (
        [
            "mülakat", "mulakat", "ofis", "sunum", "toplantı", "toplanti",
            "staj", "kurumsal", "iş görüşme", "is gorusme",
        ],
        ["iş$", "işe$", "resmi$"],
    ),
    "dis_cekim": (
        ["piknik", "sahil", "park", "açık hava", "acik hava", "dış çekim", "dis cekim"],
        ["gündüz", "gunduz", "güneş", "gunes", "dışarı", "disari"],
    ),
    "ozel_cekim": (
        ["çekim", "cekim", "fotoğraf", "fotograf", "stüdyo", "studyo", "kamera", "flaş", "video"],
        [],
    ),
}

ORTAM_KURALLARI = {
    "gece_daveti": {
        "bitis": "yarı mat / saten (flaşta kireçlenmeyen)",
        "yogunluk_carpani": 1.25,
    },
    "ofis_mulakat": {
        "bitis": "doğal mat / dengeli",
        "yogunluk_carpani": 0.90,
    },
    "dis_cekim": {
        "bitis": "ince saten / cilt dokusunu koruyan",
        "yogunluk_carpani": 0.85,
    },
    "ozel_cekim": {
        "bitis": "pürüzsüz dengeli (yansıma kontrollü)",
        "yogunluk_carpani": 1.10,
    },
    "gunluk": {
        "bitis": "hafif doğal",
        "yogunluk_carpani": 0.75,
    },
}

ALT_TON_PALETI = {
    "sicak": {
        "goz": ["şeftali", "bakır", "bronzer kahve"],
        "dudak": ["mercan", "kiremit", "sıcak gül kurusu"],
        "kacin": {
            "gece_daveti": "flaşta grileşen yüksek SPF'li baz, aşırı soğuk pembe pudra",
            "ofis_mulakat": "aşırı turuncu far, parlak simli kontür",
            "dis_cekim": "kalın kapatıcı tabakası, güneşte sarılaşan ağır baz",
            "ozel_cekim": "soğuk beyaz aydınlatıcı, kireçlenen göz altı sabitleme",
            "gunluk": "yoğun katmanlı bronzer, matlaştırıcı pudra yığılması",
        },
    },
    "soguk": {
        "goz": ["mürdüm", "soğuk gri-kahve", "leylak alt tonlu"],
        "dudak": ["ahududu", "vişne", "soğuk pembe"],
        "kacin": {
            "gece_daveti": "sarı/oksitlenen fondöten, parlak beyaz yansıma",
            "ofis_mulakat": "kiremit/turuncu ruj, sert sıcak kontür",
            "dis_cekim": "şeftali-bakır yığılması, ağır yağlı bitiş",
            "ozel_cekim": "sıcak altın ışıltı, griye çalan yüksek SPF yansıması",
            "gunluk": "koyu mürdüm katmanı, yoğun pudra maskesi",
        },
    },
    "notr": {
        "goz": ["kum beji", "yumuşak taupe", "açık kakao"],
        "dudak": ["klasik gül kurusu", "nötr nude"],
        "kacin": {
            "gece_daveti": "aşırı turuncu/bronzer yığılması, flaşta kireçlenen kalın kapatıcı",
            "ofis_mulakat": "fazla sim, tek uca kayan sıcak ya da soğuk ruj",
            "dis_cekim": "kalın maske etkisi, tek yönlü renk kaydırması",
            "ozel_cekim": "parlak T-bölgesi, dengesiz beyaz yansıma",
            "gunluk": "yoğun katman, keskin kontür çizgileri",
        },
    },
    "kararsiz": {
        "goz": ["yumuşak kahve", "nötr şampanya"],
        "dudak": ["hafif tint", "şeffaf-pembe balm"],
        "kacin": {
            "gece_daveti": "keskin alt tonlu rujlar, yüksek SPF'li beyazlatıcı baz",
            "ofis_mulakat": "fazla sim, ağır kapatıcı",
            "dis_cekim": "kalın baz, aşırı ışıltı",
            "ozel_cekim": "yüksek kontrastlı yansıma, ağır pudra",
            "gunluk": "yoğun katman",
        },
    },
}


def ortam_bul(metin: str) -> tuple[str, bool]:
    t = (metin or "").replace("İ", "i").replace("I", "ı").lower()
    t = " ".join(re.findall(r"\w+", t))
    puan = {}

    for ortam, gruplar in ANAHTARLAR.items():
        for agirlik, kelimeler in zip((2, 1), gruplar):
            for k in kelimeler:
                if k.endswith("$"):
                    desen = r"\b" + re.escape(k[:-1]) + r"\b"
                else:
                    desen = r"\b" + re.escape(k) + r"\w*"
                for m in re.finditer(desen, t):
                    sonraki = t[m.end():].split()[:1]
                    if sonraki == ["değil"] or sonraki == ["degil"]:
                        continue
                    puan[ortam] = puan.get(ortam, 0) + agirlik

    if not puan:
        return "gunluk", False
    return max(puan, key=puan.get), True


def ortam_ve_makyaj_oner(metin: str, alt_ton: str | None) -> dict:
    secilen_ortam, eslesen = ortam_bul(metin)
    ton = alt_ton if alt_ton in ALT_TON_PALETI else "kararsiz"
    kural = ORTAM_KURALLARI[secilen_ortam]
    palet = ALT_TON_PALETI[ton]
    kacin = palet["kacin"].get(secilen_ortam, palet["kacin"]["gunluk"])

    return {
        "girdi_metni": metin,
        "ortam_eslesti": eslesen,
        "algilanan_ortam": secilen_ortam,
        "alt_ton": ton,
        "bitis_onerisi": kural["bitis"],
        "yogunluk_carpani": kural["yogunluk_carpani"],
        "goz_paleti": palet["goz"],
        "dudak_tonu": palet["dudak"],
        "kacinilacaklar": kacin,
    }


def ozet_ile_birlestir(kok: Path, metin: str) -> Path:
    ozet_yolu = kok / "cikti" / "cielab_ozet.json"
    kayitlar = json.loads(ozet_yolu.read_text(encoding="utf-8"))

    ortak = []
    for item in kayitlar:
        if not item.get("ok"):
            ortak.append({
                "dosya": item.get("dosya"),
                "ok": False,
                "sebep": item.get("sebep", "analiz_basarisiz"),
            })
            continue

        oneri = ortam_ve_makyaj_oner(metin, item.get("alt_ton"))
        ortak.append({
            "dosya": item.get("dosya"),
            "ok": True,
            "cikti": item.get("cikti"),
            "once": item.get("once"),
            "sonra": item.get("sonra"),
            "oneri": oneri,
        })

    cikti_yolu = kok / "cikti" / "ortak_oneriler.json"
    cikti_yolu.write_text(
        json.dumps(ortak, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    return cikti_yolu


if __name__ == "__main__":
    kok = Path(__file__).resolve().parent
    ornek_metin = input("Etkinlik/ortam yaz (bos birakirsan 'aksam dugun var'): ").strip()
    if not ornek_metin:
        ornek_metin = "aksam dugun var"

    hedef = ozet_ile_birlestir(kok, ornek_metin)
    print(f"Tamamlandi: {hedef}")