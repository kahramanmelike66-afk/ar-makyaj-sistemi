from pathlib import Path
import subprocess
import sys
import time

kok = Path(__file__).resolve().parent

zorunlu_adimlar = [
    ("Cilt Analizi", kok / "analiz" / "cilt_analizi.py"),
    ("Alt Ton Analizi", kok / "analiz" / "alt_ton_analizi.py"),
    ("Onizleme Transfer", kok / "analiz" / "onizleme_transfer.py"),
    ("Renk Paleti", kok / "analiz" / "renk_paleti.py"),
    ("Karsilastirma Gorseli", kok / "analiz" / "karsilastirma_gorseli.py"),
    ("Rapor Ozeti", kok / "analiz" / "rapor_ozeti.py"),
]

opsiyonel_adimlar = [
    ("Toplu Alt Ton Testi", kok / "analiz" / "toplu_alt_ton_testi.py"),
    ("Test Ozet Gorseli", kok / "analiz" / "test_ozet_gorseli.py"),
]


def adim_calistir(isim: str, betik: Path, zorunlu: bool = True) -> bool:
    if not betik.exists():
        durum = "HATA" if zorunlu else "ATLANDI"
        print(f"[{durum}] {isim}: {betik} bulunamadi.")
        return not zorunlu

    baslangic = time.perf_counter()
    print(f"\n>>> {isim} calisiyor ({betik.relative_to(kok)})...")
    sonuc = subprocess.run([sys.executable, str(betik)], cwd=str(kok))
    sure = time.perf_counter() - baslangic

    if sonuc.returncode != 0:
        print(f"[HATA] {isim} cikis kodu={sonuc.returncode} ({sure:.2f} sn)")
        return False

    print(f"[TAMAM] {isim} ({sure:.2f} sn)")
    return True


def main():
    print("=== MAKYAJ AI - TAM PIPELINE BASLATILDI ===")
    toplam_baslangic = time.perf_counter()
    ozet = []

    for isim, betik in zorunlu_adimlar:
        ok = adim_calistir(isim, betik, zorunlu=True)
        ozet.append((isim, "TAMAM" if ok else "HATA"))
        if not ok:
            break

    if all(durum == "TAMAM" for _, durum in ozet):
        test_klasoru = kok / "veri" / "test_gorseller"
        if not test_klasoru.exists() or not any(test_klasoru.iterdir()):
            print("\n[BILGI] veri/test_gorseller bos veya yok; toplu test adimlari atlandi.")
            for isim, _ in opsiyonel_adimlar:
                ozet.append((isim, "ATLANDI"))
        else:
            for isim, betik in opsiyonel_adimlar:
                ok = adim_calistir(isim, betik, zorunlu=False)
                ozet.append((isim, "TAMAM" if ok else "HATA"))
                if not ok:
                    break

    toplam_sure = time.perf_counter() - toplam_baslangic
    print("\n=== OZET ===")
    for isim, durum in ozet:
        print(f"- {isim}: {durum}")
    print(f"Toplam sure: {toplam_sure:.2f} sn")

    if any(durum == "HATA" for _, durum in ozet):
        sys.exit(1)


if __name__ == "__main__":
    main()