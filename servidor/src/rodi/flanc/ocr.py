"""Nivell 2 a l'ordinador: foto del flanc → text (Tesseract) → regles del Nivell 1.

La goma en relleu és difícil de llegir. Provem diverses versions de la imatge i
ens quedem la lectura que omple més camps. Per provar una idea nova, afegiu una
funció a VARIANTS: no cal tocar res més.
"""

from __future__ import annotations

from collections.abc import Callable
from dataclasses import dataclass
from pathlib import Path

import cv2
import numpy as np
import pytesseract

from ..model import DadesFlanc
from .regles import PUNTUACIO_MAXIMA, llegeix_text, puntuacio

COSTAT_MAXIM_PX = 2000
ROTACIONS = (0, 90, 180, 270)
CONFIG_TESSERACT = "--psm 11"  # text dispers, sense suposar paràgrafs


@dataclass(frozen=True)
class LecturaFlanc:
    dades: DadesFlanc
    text: str
    variant: str


def _gris(img: np.ndarray) -> np.ndarray:
    return img


def _contrast(img: np.ndarray) -> np.ndarray:
    return cv2.createCLAHE(clipLimit=3.0, tileGridSize=(8, 8)).apply(img)


def _binaritzada(img: np.ndarray) -> np.ndarray:
    suau = cv2.GaussianBlur(_contrast(img), (3, 3), 0)
    return cv2.adaptiveThreshold(
        suau, 255, cv2.ADAPTIVE_THRESH_GAUSSIAN_C, cv2.THRESH_BINARY, 31, 10
    )


def _invertida(img: np.ndarray) -> np.ndarray:
    return 255 - _contrast(img)


VARIANTS: dict[str, Callable[[np.ndarray], np.ndarray]] = {
    "gris": _gris,
    "contrast": _contrast,
    "binaritzada": _binaritzada,
    "invertida": _invertida,
}


def llegeix_imatge(cami: Path) -> LecturaFlanc:
    img = cv2.imread(str(cami), cv2.IMREAD_GRAYSCALE)
    if img is None:
        raise ValueError(f"No es pot obrir la imatge {cami}")
    img = _redueix(img)

    millor: tuple[int, LecturaFlanc] | None = None
    for nom, variant in VARIANTS.items():
        base = variant(img)
        for graus in ROTACIONS:
            text = pytesseract.image_to_string(_gira(base, graus), config=CONFIG_TESSERACT)
            dades = llegeix_text(text)
            punts = puntuacio(dades)
            if millor is None or punts > millor[0]:
                millor = (punts, LecturaFlanc(dades, text.strip(), f"{nom}, {graus}°"))
            if punts == PUNTUACIO_MAXIMA:
                return millor[1]
    assert millor is not None
    return millor[1]


def _redueix(img: np.ndarray) -> np.ndarray:
    costat = max(img.shape[:2])
    if costat <= COSTAT_MAXIM_PX:
        return img
    escala = COSTAT_MAXIM_PX / costat
    return cv2.resize(img, None, fx=escala, fy=escala, interpolation=cv2.INTER_AREA)


def _gira(img: np.ndarray, graus: int) -> np.ndarray:
    girs = {
        90: cv2.ROTATE_90_CLOCKWISE,
        180: cv2.ROTATE_180,
        270: cv2.ROTATE_90_COUNTERCLOCKWISE,
    }
    return cv2.rotate(img, girs[graus]) if graus in girs else img
