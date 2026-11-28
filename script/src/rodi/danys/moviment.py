"""Quant es mou la peça que envolta un dany entre dos fotogrames.

Bessona de app/lib/danys/moviment.dart. Busca l'anella del voltant de la caixa (sense la
caixa, que és el que es vol jutjar) al segon fotograma, amb correlació normalitzada.
"""

from __future__ import annotations

import numpy as np

from .regles import Caixa, L, Punt

AMPLE = 160
"""Amplada de les imatges de gris on es busca."""
_CERCA_X, _CERCA_Y = 56, 40


def mou_peca(a: np.ndarray, b: np.ndarray, caixa: Caixa, escala: float) -> Punt | None:
    """`a` i `b`: grisos d'AMPLE px. `escala`: píxels del fotograma per píxel de gris."""
    h, w = a.shape
    x0, y0 = caixa.x / escala, caixa.y / escala
    cw, ch = caixa.w / escala, caixa.h / escala
    marge = max(10.0, min(20.0, max(cw, ch) / 2))
    xs = np.arange(max(0, int(x0 - marge)), min(w, int(x0 + cw + marge) + 1), 2)
    ys = np.arange(max(0, int(y0 - marge)), min(h, int(y0 + ch + marge) + 1), 2)
    gx, gy = (m.ravel() for m in np.meshgrid(xs, ys))
    fora = (gx < x0) | (gx > x0 + cw) | (gy < y0) | (gy > y0 + ch)
    gx, gy = gx[fora], gy[fora]
    if gx.size < 40:
        return None
    motlle = a[gy, gx].astype(np.float64)
    motlle -= motlle.mean()
    norma = np.sqrt((motlle**2).sum())
    if norma < 4 * np.sqrt(gx.size):  # llis: no hi ha res per seguir
        return None
    dx, dy = np.meshgrid(
        np.arange(-_CERCA_X, _CERCA_X + 1), np.arange(-_CERCA_Y, _CERCA_Y + 1), indexing="xy"
    )
    dx, dy = dx.ravel(), dy.ravel()
    dins = (gx.min() + dx >= 0) & (gx.max() + dx < w) & (gy.min() + dy >= 0) & (gy.max() + dy < h)
    dx, dy = dx[dins], dy[dins]
    if dx.size == 0:
        return None
    ref = (gy[None, :] + dy[:, None]) * w + gx[None, :] + dx[:, None]
    trossos = b.ravel()[ref].astype(np.float64)
    trossos -= trossos.mean(axis=1, keepdims=True)
    notes = (trossos @ motlle) / (np.sqrt((trossos**2).sum(axis=1)) * norma + 1e-6)
    k = int(notes.argmax())
    if notes[k] < L["coincidencia"]:
        return None
    return float(dx[k] * escala), float(dy[k] * escala)
