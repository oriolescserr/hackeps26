"""Còpies reduïdes d'una foto, fetes amb la mitjana de cada bloc."""

from __future__ import annotations

import numpy as np


def mitjana_blocs(
    canal: np.ndarray, y0: np.ndarray, y1: np.ndarray, x0: np.ndarray, x1: np.ndarray
) -> np.ndarray:
    """La mitjana de `canal` a cada bloc [y0, y1) × [x0, x1)."""
    suma = np.zeros((canal.shape[0] + 1, canal.shape[1] + 1))
    suma[1:, 1:] = canal.astype(float).cumsum(axis=0).cumsum(axis=1)
    total = (
        suma[np.ix_(y1, x1)] - suma[np.ix_(y0, x1)] - suma[np.ix_(y1, x0)] + suma[np.ix_(y0, x0)]
    )
    return total / np.outer(y1 - y0, x1 - x0)


def redueix(canal: np.ndarray, k: float) -> np.ndarray:
    """`k` vegades més petita; els blocs arriben fins al píxel que només toquen."""
    alt, ample = canal.shape
    ys, xs = np.arange(int(alt / k)), np.arange(int(ample / k))
    return mitjana_blocs(
        canal,
        np.floor(ys * k).astype(int),
        np.minimum(alt, np.ceil((ys + 1) * k).astype(int)),
        np.floor(xs * k).astype(int),
        np.minimum(ample, np.ceil((xs + 1) * k).astype(int)),
    )


def llum(rgb: np.ndarray) -> np.ndarray:
    return rgb.astype(float) @ np.array([0.299, 0.587, 0.114])


def suavitza(m: np.ndarray, nucli: tuple[int, ...]) -> np.ndarray:
    """Convolució separable amb `nucli`, repetint la vora de la imatge."""
    pesos = np.array(nucli, dtype=float) / sum(nucli)
    r = len(nucli) // 2
    for eix in (1, 0):
        marge = [(0, 0), (0, 0)]
        marge[eix] = (r, r)
        ampliada = np.pad(m, marge, mode="edge")
        m = sum(
            pes * np.take(ampliada, np.arange(i, i + m.shape[eix]), axis=eix)
            for i, pes in enumerate(pesos)
        )
    return m


def arrodoneix(v: np.ndarray) -> np.ndarray:
    """Com `round()` de Dart per a positius: el mig puja."""
    return np.floor(v + 0.5).astype(int)
