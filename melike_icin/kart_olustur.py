import html
import json
from pathlib import Path

kok = Path(__file__).resolve().parent
json_yolu = kok / "cikti" / "ortak_oneriler.json"
cikti_html = kok / "cikti" / "oneri_kartlari.html"

kayitlar = json.loads(json_yolu.read_text(encoding="utf-8"))
kartlar = []

for item in kayitlar:
    dosya = html.escape(str(item.get("dosya", "")))
    if not item.get("ok"):
        sebep = html.escape(str(item.get("sebep", "analiz_basarisiz")))
        kartlar.append(
            f'<div class="kart hata"><h3>{dosya}</h3><p>Hata: {sebep}</p></div>'
        )
        continue

    oneri = item.get("oneri", {})
    gorsel_rel = f"cielab_karsilastirma/{item.get('cikti', '')}"
    goz = ", ".join(oneri.get("goz_paleti", []))
    dudak = ", ".join(oneri.get("dudak_tonu", []))

    kartlar.append(f"""
    <div class="kart">
      <img src="{html.escape(gorsel_rel)}" alt="{dosya}">
      <div class="icerik">
        <div class="baslik">
          <strong>{dosya}</strong>
          <span class="rozet">{html.escape(str(oneri.get("algilanan_ortam", "")))}</span>
        </div>
        <p><b>Girdi:</b> {html.escape(str(oneri.get("girdi_metni", "")))}</p>
        <p><b>Alt Ton:</b> {html.escape(str(oneri.get("alt_ton", "")))} | <b>Yoğunluk:</b> {oneri.get("yogunluk_carpani", "")}x</p>
        <p><b>Bitiş:</b> {html.escape(str(oneri.get("bitis_onerisi", "")))}</p>
        <p><b>Göz:</b> {html.escape(goz)}</p>
        <p><b>Dudak:</b> {html.escape(dudak)}</p>
        <p class="kacin"><b>Kaçın:</b> {html.escape(str(oneri.get("kacinilacaklar", "")))}</p>
      </div>
    </div>
    """)

sayfa = f"""<!doctype html>
<html lang="tr">
<head>
<meta charset="utf-8">
<title>Öneri Kartları</title>
<style>
  body {{ font-family: system-ui, sans-serif; background: #111318; color: #f1f5f9; margin: 24px; }}
  .grid {{ display: grid; grid-template-columns: repeat(auto-fill, minmax(340px, 1fr)); gap: 18px; }}
  .kart {{ background: #1b1f27; border: 1px solid #2d3442; border-radius: 14px; overflow: hidden; }}
  .kart img {{ width: 100%; height: 240px; object-fit: cover; display: block; background: #000; }}
  .icerik {{ padding: 14px 16px; font-size: 14px; line-height: 1.45; }}
  .baslik {{ display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px; }}
  .rozet {{ background: #2563eb; color: #fff; padding: 3px 9px; border-radius: 999px; font-size: 12px; }}
  .kacin {{ color: #fca5a5; margin-bottom: 0; }}
  p {{ margin: 4px 0; }}
</style>
</head>
<body>
  <h2>TÜBİTAK Öneri Kartları</h2>
  <div class="grid">{''.join(kartlar)}</div>
</body>
</html>
"""

cikti_html.write_text(sayfa, encoding="utf-8")
print(f"Hazir: {cikti_html}")