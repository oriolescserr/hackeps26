"""Els models ONNX, els mateixos fitxers que porta l'app, en local i sense xarxa."""

from __future__ import annotations

import hashlib
from pathlib import Path

import cv2
import numpy as np

from ..config import DIR_MODELS
from ..contracte import taules
from .regles import Caixa, Deteccio, L, Peca, llindar

COSTAT = 640
SHA256 = {
    "model_quant.onnx": "8ce4fd14a2bdfde54dda0aab3ebc1f8b58e23ce1f5d6429337e4675338b4e75c",
    "peces_quant.onnx": "7470f2a68ed26c25c58c5d3307be976baf478b180ab3601599dbcbe10fb9b6bb",
}


def _sessio(nom: str):
    import onnxruntime as ort

    cami: Path = DIR_MODELS / nom
    if not cami.exists():
        raise FileNotFoundError(f"Falta {cami}. Executeu `make models`.")
    if hashlib.sha256(cami.read_bytes()).hexdigest() != SHA256[nom]:
        raise ValueError(f"{cami} no és el fitxer esperat. Executeu `make models`.")
    opcions = ort.SessionOptions()
    opcions.intra_op_num_threads = 6
    return ort.InferenceSession(str(cami), opcions, providers=["CPUExecutionProvider"])


def prepara(imatge: np.ndarray) -> tuple[np.ndarray, float, int, int]:
    """Imatge BGR → tensor de 640×640 amb vores grises, l'escala i les vores."""
    h, w = imatge.shape[:2]
    k = COSTAT / max(h, w)
    nw, nh = round(w * k), round(h * k)
    dx, dy = (COSTAT - nw) // 2, (COSTAT - nh) // 2
    llenc = np.full((COSTAT, COSTAT, 3), 114, np.uint8)
    llenc[dy : dy + nh, dx : dx + nw] = cv2.resize(imatge, (nw, nh))
    x = llenc[..., ::-1].transpose(2, 0, 1)[None].astype(np.float32) / 255
    return np.ascontiguousarray(x), k, dx, dy


class DetectorDanys:
    def __init__(self) -> None:
        self._s = _sessio("model_quant.onnx")
        self._classes: list[str] = taules().danys["classes"]

    def detecta(self, imatge: np.ndarray) -> list[Deteccio]:
        x, k, dx, dy = prepara(imatge)
        p = self._s.run(None, {"images": x})[0][0]
        surt = []
        for c, nom in enumerate(self._classes):
            minim = llindar(nom)
            if minim is None:
                continue
            for i in np.flatnonzero(p[4 + c] >= minim):
                cx, cy, w, h = (float(v) for v in p[:4, i])
                caixa = Caixa((cx - w / 2 - dx) / k, (cy - h / 2 - dy) / k, w / k, h / k)
                surt.append(Deteccio(nom, float(p[4 + c, i]), caixa))
        return surt


class LectorPeces:
    """Diu quines peces del cotxe es veuen i quina hi ha sota una caixa."""

    def __init__(self) -> None:
        self._s = _sessio("peces_quant.onnx")
        self._noms: list[str] = taules().danys["peces"]

    def llegeix(self, imatge: np.ndarray, dany: Caixa) -> list[Peca]:
        x, k, dx, dy = prepara(imatge)
        p, protos = (r[0] for r in self._s.run(None, {"images": x}))
        notes = p[4:25]
        millor = notes.argmax(axis=0)
        triades: list[tuple[int, Caixa]] = []
        for i in sorted(
            np.flatnonzero(notes.max(axis=0) >= L["confianca_peca"]),
            key=lambda i: -notes[millor[i], i],
        ):
            cx, cy, w, h = (float(v) for v in p[:4, i])
            caixa = Caixa(cx - w / 2, cy - h / 2, w, h)
            if all(caixa.iou(c) <= L["iou"] for _, c in triades):
                triades.append((int(i), caixa))
        punts = [
            (
                (dany.x + dany.w * (2 * a + 1) / 10) * k + dx,
                (dany.y + dany.h * (2 * b + 1) / 10) * k + dy,
            )
            for a in range(5)
            for b in range(5)
        ]
        surt = []
        for i, c in triades:
            dins = 0
            for px, py in punts:
                if not (c.x <= px <= c.x + c.w and c.y <= py <= c.y + c.h):
                    continue
                mx, my = min(159, max(0, int(px / 4))), min(159, max(0, int(py / 4)))
                dins += bool(p[25:, i] @ protos[:, my, mx] > 0)
            caixa = Caixa((c.x - dx) / k, (c.y - dy) / k, c.w / k, c.h / k)
            surt.append(Peca(self._noms[millor[i]], float(notes[millor[i], i]), caixa, dins))
        return surt
