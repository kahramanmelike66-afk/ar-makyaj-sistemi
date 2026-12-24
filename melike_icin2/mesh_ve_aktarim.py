import json
from pathlib import Path

import cv2
import mediapipe as mp
import numpy as np
from mediapipe.tasks import python as mp_python
from mediapipe.tasks.python import vision as mp_vision

MEDIAPIPE_KURULU = True
_LANDMARKER = None


def _get_landmarker():
    global _LANDMARKER
    if _LANDMARKER is not None:
        return _LANDMARKER

    model_path = Path(__file__).resolve().parent / "face_landmarker.task"
    if not model_path.exists():
        return None

    base_options = mp_python.BaseOptions(model_asset_path=str(model_path))
    options = mp_vision.FaceLandmarkerOptions(
        base_options=base_options,
        num_faces=1,
    )
    _LANDMARKER = mp_vision.FaceLandmarker.create_from_options(options)
    return _LANDMARKER


def mesh_noktalari_cikar(bgr_img):
    if bgr_img is None:
        return None

    landmarker = _get_landmarker()
    if landmarker is None:
        return None

    rgb = cv2.cvtColor(bgr_img, cv2.COLOR_BGR2RGB)
    mp_img = mp.Image(image_format=mp.ImageFormat.SRGB, data=rgb)
    sonuc = landmarker.detect(mp_img)

    if not sonuc.face_landmarks:
        return None

    noktalar = [[lm.x, lm.y, lm.z] for lm in sonuc.face_landmarks[0]]
    return np.array(noktalar, dtype=np.float32)


def kayma_hatasi_hesapla(mesh_a, mesh_b):
    if mesh_a is None or mesh_b is None:
        return None
    if mesh_a.shape != mesh_b.shape:
        return None
    fark = np.linalg.norm(mesh_a - mesh_b, axis=1)
    return float(np.mean(fark))


def oneri_parametresi_hazirla(kok_dizin):
    kok = Path(kok_dizin)
    json_yolu = kok / "cikti" / "ortak_oneriler.json"
    if not json_yolu.exists():
        json_yolu = kok / "ortak_oneriler.json"
    if not json_yolu.exists():
        return {}

    with json_yolu.open("r", encoding="utf-8") as f:
        veri = json.load(f)

    if isinstance(veri, list):
        veri = next(
            (item.get("oneri", {}) for item in veri if isinstance(item, dict) and item.get("ok")),
            {},
        )
        if veri:
            veri = {
                "ortam": veri.get("algilanan_ortam", "gunluk"),
                "alt_ton": veri.get("alt_ton", "notr"),
                "carpan": veri.get("yogunluk_carpani", 1.0),
                "goz": veri.get("goz_paleti", []),
                "dudak": veri.get("dudak_tonu", []),
            }

    return {
        "ortam": veri.get("ortam", "gunluk"),
        "alt_ton": veri.get("alt_ton", "notr"),
        "carpan": veri.get("carpan", 1.0),
        "goz": veri.get("goz", []),
        "dudak": veri.get("dudak", []),
    }


if __name__ == "__main__":
    kok = Path(__file__).resolve().parent
    param = oneri_parametresi_hazirla(kok)
    test_klasoru = kok / "veri" / "test_gorseller"
    uzantilar = {".jpg", ".jpeg", ".png", ".webp"}
    dosyalar = sorted(
        p for p in test_klasoru.glob("*")
        if p.is_file() and p.suffix.lower() in uzantilar
    ) if test_klasoru.exists() else []

    meshes = {}
    kaymalar = {}
    onceki_ad = None
    onceki_mesh = None

    for dosya in dosyalar:
        veri = np.fromfile(str(dosya), dtype=np.uint8)
        img = cv2.imdecode(veri, cv2.IMREAD_COLOR)
        mesh = mesh_noktalari_cikar(img)
        if mesh is None:
            continue

        meshes[dosya.name] = mesh.shape
        if onceki_mesh is not None:
            kayma = kayma_hatasi_hesapla(onceki_mesh, mesh)
            if kayma is not None:
                kaymalar[f"{onceki_ad}->{dosya.name}"] = kayma
        onceki_ad = dosya.name
        onceki_mesh = mesh

    cikti = {"shapes": {ad: list(s) for ad, s in meshes.items()}, "kayma_hatalari": kaymalar}
    cikti_yolu = kok / "cikti" / "mesh_ozeti.json"
    cikti_yolu.parent.mkdir(parents=True, exist_ok=True)
    cikti_yolu.write_text(json.dumps(cikti, ensure_ascii=False, indent=2), encoding="utf-8")

    print("PSGAN/Mesh parametreleri:", param)
    print("MediaPipe kurulu mu?:", MEDIAPIPE_KURULU)
    print("face_landmarker.task var mı?:", (kok / "face_landmarker.task").exists())
    print(f"Mesh ozeti yazildi: {cikti_yolu}")
    