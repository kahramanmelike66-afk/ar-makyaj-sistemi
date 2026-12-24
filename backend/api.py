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
