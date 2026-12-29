"""AR Makyaj Sistemi — Python Backend REST API (FastAPI).

Ekip arkadaşının `melike_icin2` içindeki görüntü işleme ve öneri modüllerini
(`cielab_iyilestirme.py`, `duzeltmeler.py`, `ortam_onerici.py`, `mesh_ve_aktarim.py`)
hiç bozmadan Flutter AR frontend'in bağlanabileceği HTTP JSON uç noktalarına açar.

Çalıştırma:
    cd backend
    pip install -r requirements.txt
    uvicorn api:app --host 0.0.0.0 --port 8000 --reload
"""

from __future__ import annotations

import base64
import json
from pathlib import Path
from typing import Any

import cv2
import numpy as np
from fastapi import FastAPI, File, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

import cielab_iyilestirme as cielab
from duzeltmeler import yuz_cilt_maskesi
from ortam_onerici import ortam_ve_makyaj_oner

# İyileştirilmiş 3-bölge (sol yanak, sağ yanak, alın) cilt maskesini bağla
cielab._yuz_cilt_maskesi = yuz_cilt_maskesi

try:
    import mesh_ve_aktarim as mesh_mod
    _MESH_AVAILABLE = True
except Exception:
    mesh_mod = None
    _MESH_AVAILABLE = False

KOK = Path(__file__).resolve().parent

app = FastAPI(
    title="AR Makyaj Sistemi Backend API",
    version="2.0.0",
    description=(
        "CIE L*a*b* cilt kalibrasyonu, alt ton analizi, MediaPipe 3D Face Mesh "
        "ve Türkçe doğal dil ortam/etkinlik makyaj öneri servisi."
    ),
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


class RecommendRequest(BaseModel):
    metin: str
    alt_ton: str | None = "notr"


class Base64ImageRequest(BaseModel):
    image_base64: str
    clahe_aktif: bool = True
    include_mesh: bool = False


class PsganTransferPreviewRequest(BaseModel):
    image_base64: str
    lip_hex: str = "#AF5762"
    blush_hex: str = "#DF8599"
    contour_hex: str | None = None
    lip_alpha: float = 0.45
    blush_alpha: float = 0.25
    contour_alpha: float = 0.20


# MediaPipe 478 Face Landmarker dudak & yanak poligon indeksleri
_MP_OUTER_LIP_IDX = [
    61, 146, 91, 181, 84, 17, 314, 405, 321, 375, 291,
    409, 270, 269, 267, 0, 37, 39, 40, 185,
]
_MP_INNER_LIP_IDX = [
    78, 95, 88, 178, 87, 14, 317, 402, 318, 324, 308,
    415, 310, 311, 312, 13, 82, 81, 80, 191,
]


def _hex_to_bgr(hex_str: str) -> tuple[int, int, int]:
    cleaned = hex_str.strip().lstrip("#")
    if len(cleaned) != 6:
        raise HTTPException(status_code=400, detail=f"Geçersiz HEX renk: {hex_str}")
    try:
        r = int(cleaned[0:2], 16)
        g = int(cleaned[2:4], 16)
        b = int(cleaned[4:6], 16)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=f"Geçersiz HEX renk: {hex_str}") from exc
    return (b, g, r)


def _blend_lab_mask(
    img_bgr: np.ndarray,
    mask: np.ndarray,
    target_bgr: tuple[int, int, int],
    chroma_weight: float = 0.85,
    light_weight: float = 0.35,
) -> np.ndarray:
    """Cilt gözenek ve ışık dokusunu koruyarak CIE L*a*b* uzayında pigment harmanlar."""
    img_lab = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2LAB).astype(np.float32)
    swatch = np.full((1, 1, 3), target_bgr, dtype=np.uint8)
    target_lab = cv2.cvtColor(swatch, cv2.COLOR_BGR2LAB).astype(np.float32)[0, 0]

    m = np.clip(mask, 0.0, 1.0)
    img_lab[:, :, 0] = img_lab[:, :, 0] * (1.0 - m * light_weight) + target_lab[0] * (m * light_weight)
    img_lab[:, :, 1] = img_lab[:, :, 1] * (1.0 - m * chroma_weight) + target_lab[1] * (m * chroma_weight)
    img_lab[:, :, 2] = img_lab[:, :, 2] * (1.0 - m * chroma_weight) + target_lab[2] * (m * chroma_weight)

    out_lab = np.clip(img_lab, 0, 255).astype(np.uint8)
    return cv2.cvtColor(out_lab, cv2.COLOR_LAB2BGR)


def _decode_bgr(raw_bytes: bytes) -> np.ndarray:
    arr = np.frombuffer(raw_bytes, dtype=np.uint8)
    bgr = cv2.imdecode(arr, cv2.IMREAD_COLOR)
    if bgr is None:
        raise HTTPException(status_code=400, detail="Görüntü çözümlenemedi.")
    return bgr


def _run_cielab_and_mesh(
    bgr: np.ndarray,
    clahe_aktif: bool = True,
    include_mesh: bool = False,
) -> dict[str, Any]:
    sonuc = cielab.cielab_iyilestir(bgr, clahe_aktif=clahe_aktif)
    yanit: dict[str, Any] = {
        "ok": bool(sonuc.get("ok", False)),
        "alt_ton": sonuc.get("alt_ton"),
        "once": sonuc.get("once"),
        "sonra": sonuc.get("sonra"),
        "sebep": sonuc.get("sebep"),
    }

    if include_mesh and _MESH_AVAILABLE and mesh_mod is not None:
        mesh = mesh_mod.mesh_noktalari_cikar(bgr)
        yanit["mesh_point_count"] = int(mesh.shape[0]) if mesh is not None else 0
    return yanit


@app.get("/api/health")
def health() -> dict[str, Any]:
    return {
        "status": "ok",
        "service": "AR Makyaj Sistemi Backend",
        "version": "2.0.0",
        "modules": [
            "cielab_iyilestirme",
            "duzeltmeler",
            "ortam_onerici",
            "mesh_ve_aktarim",
        ],
        "mediapipe_available": _MESH_AVAILABLE,
        "landmarker_ready": (KOK / "face_landmarker.task").exists(),
    }


@app.post("/api/recommend")
def recommend_occasion(req: RecommendRequest) -> dict[str, Any]:
    """Serbest Türkçe etkinlik/ortam cümlesi + cilt alt tonundan makyaj önerisi üretir."""
    oneri = ortam_ve_makyaj_oner(req.metin, req.alt_ton)
    return {"ok": True, "source": "python_backend", "oneri": oneri}


@app.post("/api/analyze-cielab")
async def analyze_cielab_upload(
    file: UploadFile = File(...),
    clahe_aktif: bool = True,
    include_mesh: bool = False,
) -> dict[str, Any]:
    """Yüklenen yüz fotoğrafında CIE L*a*b* kalibrasyonu ve alt ton analizi yapar."""
    raw = await file.read()
    bgr = _decode_bgr(raw)
    return _run_cielab_and_mesh(
        bgr,
        clahe_aktif=clahe_aktif,
        include_mesh=include_mesh,
    )


@app.post("/api/analyze-cielab-base64")
def analyze_cielab_base64(req: Base64ImageRequest) -> dict[str, Any]:
    """Base64 kodlu yüz görüntüsünde CIE L*a*b* kalibrasyonu ve alt ton analizi yapar."""
    try:
        raw = base64.b64decode(req.image_base64)
    except Exception as exc:
        raise HTTPException(status_code=400, detail=f"Geçersiz base64: {exc}") from exc
    bgr = _decode_bgr(raw)
    return _run_cielab_and_mesh(
        bgr,
        clahe_aktif=req.clahe_aktif,
        include_mesh=req.include_mesh,
    )


@app.post("/api/psgan-transfer-preview")
def psgan_transfer_preview(req: PsganTransferPreviewRequest) -> dict[str, Any]:
    """MediaPipe 478 noktaları ve CIE L*a*b* harmanlamayla fotoğraf üzerinde makyaj transferi üretir."""
    try:
        raw = base64.b64decode(req.image_base64)
    except Exception as exc:
        raise HTTPException(status_code=400, detail=f"Geçersiz base64: {exc}") from exc

    bgr = _decode_bgr(raw)
    h, w = bgr.shape[:2]
    if w > 720:
        scale = 720.0 / float(w)
        bgr = cv2.resize(bgr, (720, int(h * scale)), interpolation=cv2.INTER_AREA)
        h, w = bgr.shape[:2]

    lip_bgr = _hex_to_bgr(req.lip_hex)
    blush_bgr = _hex_to_bgr(req.blush_hex)
    contour_bgr = _hex_to_bgr(req.contour_hex) if req.contour_hex else None

    lip_mask = np.zeros((h, w), dtype=np.float32)
    blush_mask = np.zeros((h, w), dtype=np.float32)
    contour_mask = np.zeros((h, w), dtype=np.float32)

    mesh = (
        mesh_mod.mesh_noktalari_cikar(bgr)
        if (_MESH_AVAILABLE and mesh_mod is not None)
        else None
    )
    used_mesh_points = 0

    if mesh is not None and mesh.shape[0] >= 468:
        used_mesh_points = int(mesh.shape[0])
        pts = np.stack([mesh[:, 0] * w, mesh[:, 1] * h], axis=1).astype(np.int32)

        outer_lip = pts[_MP_OUTER_LIP_IDX]
        inner_lip = pts[_MP_INNER_LIP_IDX]
        cv2.fillPoly(lip_mask, [outer_lip], float(np.clip(req.lip_alpha, 0.0, 0.9)))
        cv2.fillPoly(lip_mask, [inner_lip], 0.0)
        lip_blur = max(5, (int(min(w, h) * 0.012) | 1))
        lip_mask = cv2.GaussianBlur(lip_mask, (lip_blur, lip_blur), 0)

        face_w = float(max(24, np.max(pts[:, 0]) - np.min(pts[:, 0])))
        face_h = float(max(24, np.max(pts[:, 1]) - np.min(pts[:, 1])))
        cheek_axes = (max(8, int(face_w * 0.14)), max(8, int(face_h * 0.08)))
        left_cheek = tuple(int(v) for v in pts[205])
        right_cheek = tuple(int(v) for v in pts[425])
        cv2.ellipse(blush_mask, left_cheek, cheek_axes, -15, 0, 360, float(np.clip(req.blush_alpha, 0.0, 0.7)), -1)
        cv2.ellipse(blush_mask, right_cheek, cheek_axes, 15, 0, 360, float(np.clip(req.blush_alpha, 0.0, 0.7)), -1)
        blush_blur = max(15, (int(min(w, h) * 0.065) | 1))
        blush_mask = cv2.GaussianBlur(blush_mask, (blush_blur, blush_blur), 0)

        if contour_bgr is not None:
            contour_axes = (max(10, int(face_w * 0.16)), max(6, int(face_h * 0.05)))
            left_hollow = tuple(int(v) for v in pts[147])
            right_hollow = tuple(int(v) for v in pts[376])
            cv2.ellipse(contour_mask, left_hollow, contour_axes, -25, 0, 360, float(np.clip(req.contour_alpha, 0.0, 0.6)), -1)
            cv2.ellipse(contour_mask, right_hollow, contour_axes, 25, 0, 360, float(np.clip(req.contour_alpha, 0.0, 0.6)), -1)
            contour_mask = cv2.GaussianBlur(contour_mask, (blush_blur, blush_blur), 0)

        source = "python_mediapipe_psgan"
    else:
        fx, fy, fw, fh = int(w * 0.2), int(h * 0.15), int(w * 0.6), int(h * 0.7)
        cheek_axes = (max(8, int(fw * 0.11)), max(8, int(fh * 0.09)))
        cv2.ellipse(blush_mask, (int(fx + fw * 0.26), int(fy + fh * 0.60)), cheek_axes, 0, 0, 360, float(np.clip(req.blush_alpha, 0.0, 0.7)), -1)
        cv2.ellipse(blush_mask, (int(fx + fw * 0.74), int(fy + fh * 0.60)), cheek_axes, 0, 0, 360, float(np.clip(req.blush_alpha, 0.0, 0.7)), -1)
        cv2.ellipse(lip_mask, (int(fx + fw * 0.50), int(fy + fh * 0.80)), (max(10, int(fw * 0.13)), max(5, int(fh * 0.045))), 0, 0, 360, float(np.clip(req.lip_alpha, 0.0, 0.9)), -1)
        blur_k = max(15, (int(min(w, h) * 0.075) | 1))
        blush_mask = cv2.GaussianBlur(blush_mask, (blur_k, blur_k), 0)
        lip_mask = cv2.GaussianBlur(lip_mask, (max(7, blur_k // 2 | 1), max(7, blur_k // 2 | 1)), 0)
        if contour_bgr is not None:
            contour_axes = (max(10, int(fw * 0.13)), max(6, int(fh * 0.05)))
            cv2.ellipse(contour_mask, (int(fx + fw * 0.20), int(fy + fh * 0.68)), contour_axes, -22, 0, 360, float(np.clip(req.contour_alpha, 0.0, 0.6)), -1)
            cv2.ellipse(contour_mask, (int(fx + fw * 0.80), int(fy + fh * 0.68)), contour_axes, 22, 0, 360, float(np.clip(req.contour_alpha, 0.0, 0.6)), -1)
            contour_mask = cv2.GaussianBlur(contour_mask, (blur_k, blur_k), 0)
        source = "python_opencv_fallback"

    result = bgr.copy()
    if contour_bgr is not None:
        result = _blend_lab_mask(result, contour_mask, contour_bgr, chroma_weight=0.72, light_weight=0.45)
    result = _blend_lab_mask(result, blush_mask, blush_bgr, chroma_weight=0.78, light_weight=0.20)
    result = _blend_lab_mask(result, lip_mask, lip_bgr, chroma_weight=0.90, light_weight=0.42)

    ok_enc, encoded = cv2.imencode(".jpg", result, [int(cv2.IMWRITE_JPEG_QUALITY), 90])
    if not ok_enc:
        raise HTTPException(status_code=500, detail="Görsel kodlanamadı.")

    return {
        "ok": True,
        "source": source,
        "used_mesh_points": used_mesh_points,
        "applied_hex": {
            "lip": req.lip_hex,
            "blush": req.blush_hex,
            "contour": req.contour_hex,
        },
        "preview_base64": base64.b64encode(encoded.tobytes()).decode("ascii"),
    }


@app.get("/api/demo-summary")
def demo_summary() -> dict[str, Any]:
    """Backend'in son toplu test çıktıları (ortak_oneriler.json ve mesh_ozeti.json)."""
    ortak_path = KOK / "cikti" / "ortak_oneriler.json"
    mesh_path = KOK / "cikti" / "mesh_ozeti.json"
    ortak = (
        json.loads(ortak_path.read_text(encoding="utf-8"))
        if ortak_path.exists()
        else []
    )
    mesh = (
        json.loads(mesh_path.read_text(encoding="utf-8"))
        if mesh_path.exists()
        else {}
    )
    return {"ok": True, "ortak_oneriler": ortak, "mesh_ozeti": mesh}
