"""Una moneda que no es mira de cara surt ovalada: l'el·lipse, el seu ajust i com es redreça.

Bessona de app/lib/profunditat/ellipse.dart.
"""

from __future__ import annotations

import math
from collections.abc import Sequence
from dataclasses import dataclass, replace

import numpy as np

Punt = tuple[float, float]


@dataclass(frozen=True)
class Ellipse:
    x: float
    y: float
    semi_major: float
    semi_menor: float
    angle: float
    """Direcció de l'eix gran, en radians."""

    @property
    def proporcio(self) -> float:
        """1 és una rodona; com més petit, més inclinada la moneda."""
        return self.semi_menor / self.semi_major

    def escalada(self, k: float) -> Ellipse:
        return Ellipse(self.x * k, self.y * k, self.semi_major * k, self.semi_menor * k, self.angle)

    def eixos(self, k: float) -> Ellipse:
        """El mateix oval, amb el mateix centre i `k` vegades més gran."""
        return replace(self, semi_major=self.semi_major * k, semi_menor=self.semi_menor * k)

    def punts(self, t: np.ndarray) -> np.ndarray:
        """Els punts de la vora als paràmetres `t` (0 a 2π)."""
        c, s = math.cos(self.angle), math.sin(self.angle)
        x, y = self.semi_major * np.cos(t), self.semi_menor * np.sin(t)
        return np.column_stack([self.x + x * c - y * s, self.y + x * s + y * c])

    def redreca(self, p: Punt) -> Punt:
        """Estira l'eix petit fins que la moneda és rodona, de radi `semi_major`."""
        c, s = math.cos(self.angle), math.sin(self.angle)
        dx, dy = p[0] - self.x, p[1] - self.y
        u = dx * c + dy * s
        v = (-dx * s + dy * c) / self.proporcio
        return self.x + u * c - v * s, self.y + u * s + v * c


def ajusta_ellipses(grups: Sequence[np.ndarray]) -> list[Ellipse] | None:
    """El·lipses amb el mateix centre, forma i gir però mides diferents, una per grup de punts."""
    tots = np.concatenate(grups)
    n = 4 + len(grups)
    if len(tots) < n + 1:
        return None
    mitjana = tots.mean(axis=0)
    escala = math.sqrt(float(((tots - mitjana) ** 2).sum()) / (2 * len(tots)))
    if escala == 0:
        return None

    # A(x² − y²) + Bxy + Dx + Ey + Fj = −y², amb C = 1 − A. Mínims quadrats.
    x, y = ((tots - mitjana) / escala).T
    files = np.zeros((len(tots), n))
    files[:, 0], files[:, 1], files[:, 2], files[:, 3] = x * x - y * y, x * y, x, y
    inici = 0
    for j, grup in enumerate(grups):
        files[inici : inici + len(grup), 4 + j] = 1
        inici += len(grup)
    try:
        sol = np.linalg.solve(files.T @ files, files.T @ (-y * y))
    except np.linalg.LinAlgError:
        return None

    a, b, d, e = float(sol[0]), float(sol[1]) / 2, float(sol[2]), float(sol[3])
    c = 1 - a
    det = a * c - b * b
    mig, delta = (a + c) / 2, math.hypot((a - c) / 2, b)
    petit, gran = mig - delta, mig + delta
    if not (det > 0 and petit > 0):
        return None
    cx, cy = (-d * c + b * e) / (2 * det), (-a * e + b * d) / (2 * det)
    # L'eix gran de l'el·lipse és el del valor propi petit.
    if delta < 1e-12:
        angle = 0.0
    elif abs(b) > 1e-12:
        angle = math.atan2(petit - a, b)
    else:
        angle = 0.0 if a <= c else math.pi / 2

    resultat = []
    for j in range(len(grups)):
        k = a * cx * cx + 2 * b * cx * cy + c * cy * cy - float(sol[4 + j])
        if not k > 0:
            return None
        resultat.append(
            Ellipse(
                float(mitjana[0]) + cx * escala,
                float(mitjana[1]) + cy * escala,
                math.sqrt(k / petit) * escala,
                math.sqrt(k / gran) * escala,
                angle,
            )
        )
    return resultat
