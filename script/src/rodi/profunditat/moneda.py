"""Nivell 3: fondària del dibuix amb una moneda dreta dins la ranura.

La moneda té una mida coneguda. Amb uns quants punts de la vora visible es
reconstrueix el cercle sencer, també la part que la goma amaga. La fondària és el
tros de cercle que queda per sota de la línia de la goma.

Aquí hi ha el càlcul; els punts els troben els mòduls `detecta_*`. Bessona de
app/lib/profunditat/moneda.dart.
"""

from __future__ import annotations

from collections.abc import Sequence
from dataclasses import dataclass, replace

import numpy as np

from .ellipse import Ellipse, Punt

DIAMETRES_MM = {"1€": 23.25, "2€": 25.75}


@dataclass(frozen=True)
class Cercle:
    x: float
    y: float
    r: float
    error_rms_px: float


@dataclass(frozen=True)
class MesuraMoneda:
    profunditat_mm: float
    mm_per_px: float
    error_ajust_mm: float
    """Com de rodons són els punts marcats. Més de 0,3 mm vol dir foto torta o punt mal posat."""
    cercle: Cercle


def ajusta_cercle(punts: Sequence[Punt]) -> Cercle:
    """Cercle per mínims quadrats (x² + y² = a·x + b·y + c)."""
    if len(punts) < 3:
        raise ValueError("Calen com a mínim tres punts de la vora de la moneda.")
    p = np.asarray(punts, dtype=float)
    mitjana = p.mean(axis=0)
    x, y = (p - mitjana).T
    a, b, c = np.linalg.lstsq(np.column_stack([x, y, np.ones_like(x)]), x**2 + y**2, rcond=None)[0]
    cx, cy = a / 2, b / 2
    r = float(np.sqrt(c + cx**2 + cy**2))
    error = float(np.sqrt(np.mean((np.hypot(x - cx, y - cy) - r) ** 2)))
    return Cercle(x=float(cx + mitjana[0]), y=float(cy + mitjana[1]), r=r, error_rms_px=error)


def profunditat_des_de_punts(
    vora: Sequence[Punt], linia_goma: tuple[Punt, Punt], diametre_mm: float
) -> MesuraMoneda:
    """Fondària a partir de punts de la vora de la moneda i dos punts de la goma."""
    cercle = ajusta_cercle(vora)
    (x1, y1), (x2, y2) = linia_goma
    llargada = float(np.hypot(x2 - x1, y2 - y1))
    if llargada < 1:
        raise ValueError("Els dos punts de la goma són massa a prop.")
    nx, ny = -(y2 - y1) / llargada, (x2 - x1) / llargada
    # La normal ha d'apuntar cap a la part visible de la moneda.
    if sum((px - x1) * nx + (py - y1) * ny for px, py in vora) < 0:
        nx, ny = -nx, -ny
    alcada_centre = (cercle.x - x1) * nx + (cercle.y - y1) * ny
    mm_per_px = diametre_mm / (2 * cercle.r)
    return MesuraMoneda(
        profunditat_mm=(cercle.r - alcada_centre) * mm_per_px,
        mm_per_px=mm_per_px,
        error_ajust_mm=cercle.error_rms_px * mm_per_px,
        cercle=cercle,
    )


def mesura_inclinada(
    vora: Ellipse, linia_goma: tuple[Punt, Punt], diametre_mm: float
) -> MesuraMoneda:
    """Amb la moneda inclinada: es redrecen la vora i la goma i es fa el mateix càlcul."""
    angles = np.arange(24) * np.pi / 12
    rodona = replace(vora, semi_menor=vora.semi_major, angle=0.0).punts(angles)
    return profunditat_des_de_punts(
        rodona, (vora.redreca(linia_goma[0]), vora.redreca(linia_goma[1])), diametre_mm
    )
