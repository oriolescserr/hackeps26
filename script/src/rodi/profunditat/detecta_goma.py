"""Troba la línia de la goma al costat de la moneda: la vora fosca de la ranura.

És una ratlla més fosca que la goma dels dos costats, recta, que surt de la part de
baix de la moneda cap enfora. Si n'hi ha més d'una, compta la més alta. Si no se'n veu
cap de clara, no es proposa res.

Bessona de app/lib/profunditat/detecta_goma.dart.
"""

from __future__ import annotations

import math
from dataclasses import dataclass, replace

import numpy as np

from .ellipse import Ellipse, Punt
from .imatge import arrodoneix, llum, mitjana_blocs, suavitza

_PASSADES = ((100.0, 10), (90.0, 9), (115.0, 11), (100.0, 13))
"""Semieix de la moneda a la còpia reduïda, i a quants píxels de la ratlla es compara."""

_COINCIDENCIES_MINIMES = 3
_CONTRAST_PUNT = 11.0
_CONTRAST_LINIA = 28.0


@dataclass(frozen=True)
class _Linia:
    x: float
    y: float
    angle: float
    cap: int
    """1 si la ratlla surt de la moneda seguint l'angle, -1 si va al revés."""
    forca: float


class _Gris:
    def __init__(self, llums: np.ndarray, factor: float) -> None:
        alt, ample = llums.shape
        self.factor = factor
        self.w, self.h = int(ample / factor + 0.5), int(alt / factor + 0.5)

        def blocs(n: int, limit: int) -> tuple[np.ndarray, np.ndarray]:
            i = np.arange(n)
            a = np.minimum(limit - 1, np.floor(i * factor).astype(int))
            b = np.minimum(limit, np.floor((i + 1) * factor).astype(int))
            return a, np.maximum(a + 1, b)

        self.v = suavitza(
            mitjana_blocs(llums, *blocs(self.h, alt), *blocs(self.w, ample)), (1, 2, 1)
        )

    def a(self, x: np.ndarray, y: np.ndarray) -> np.ndarray:
        return self.v[np.clip(arrodoneix(y), 0, self.h - 1), np.clip(arrodoneix(x), 0, self.w - 1)]

    def fosc(self, x: np.ndarray, y: np.ndarray, nx: float, ny: float, vora: int) -> np.ndarray:
        """Quant més fosc és el punt que la goma dels dos costats de la ratlla."""
        costats = np.minimum(
            self.a(x + vora * nx, y + vora * ny), self.a(x - vora * nx, y - vora * ny)
        )
        return costats - self.a(x, y)


def _passada(llums: np.ndarray, moneda: Ellipse, mida: float, vora: int) -> _Linia | None:
    """La ratlla més alta d'una passada, en píxels de la foto."""
    gris = _Gris(llums, moneda.semi_major / mida)
    e = moneda.escalada(1 / gris.factor)
    c, s = math.cos(e.angle), math.sin(e.angle)
    mitja_alcada = math.hypot(e.semi_major * s, e.semi_menor * c)
    mitja_amplada = math.hypot(e.semi_major * c, e.semi_menor * s)

    def dins(x: np.ndarray, y: np.ndarray) -> np.ndarray:
        dx, dy = x - e.x, y - e.y
        p = (dx * c + dy * s) / e.semi_major
        q = (-dx * s + dy * c) / e.semi_menor
        return p * p + q * q < 1

    llarg = int(e.semi_major + 0.5)
    tram = int(0.6 * e.semi_major + 0.5)
    passos = np.arange(math.ceil(1.4 * mitja_amplada))
    alcades = np.arange(e.y + 0.25 * mitja_alcada, e.y + 1.02 * mitja_alcada, 2)
    alcades = alcades[dins(np.full_like(alcades, e.x), alcades)]
    trobades: list[_Linia] = []
    for graus in range(-44, 45, 2):
        dx, dy = math.cos(math.radians(graus)), math.sin(math.radians(graus))
        nx, ny = -dy, dx
        for costat in (1, -1):
            # Fins on cada ratlla surt de la moneda.
            fora = ~dins(e.x + costat * passos * dx, alcades[:, None] + costat * passos * dy)
            surt = fora.any(axis=1)
            ys, sortides = alcades[surt], fora[surt].argmax(axis=1)
            d = sortides[:, None] + 4 + np.arange(tram)
            x = e.x + costat * d * dx
            y = ys[:, None] + costat * d * dy
            cap = ((x >= 0) & (y >= 0) & (x < gris.w - 1) & (y < gris.h - 1)).all(axis=1)
            if not cap.any():
                continue
            ys, sortides, x, y = ys[cap], sortides[cap], x[cap], y[cap]
            mig = gris.fosc(x, y, nx, ny, vora)
            valors = np.maximum.reduce(
                [
                    mig,
                    gris.fosc(x + 1.5 * nx, y + 1.5 * ny, nx, ny, vora),
                    gris.fosc(x - 1.5 * nx, y - 1.5 * ny, nx, ny, vora),
                ]
            )
            fosca = valors > _CONTRAST_PUNT
            bones = (
                (fosca.mean(axis=1) >= 0.75)
                & (fosca[:, :20].sum(axis=1) / 20 >= 0.5)
                & (np.sort(valors, axis=1)[:, tram // 2] >= _CONTRAST_LINIA)
            )
            # Just sobre la recta, sense marge: diu si passa pel mig de la ratlla.
            centrat = np.maximum(0, mig).sum(axis=1)
            for i in np.flatnonzero(bones):
                trobades.append(
                    _Linia(
                        float(e.x + costat * sortides[i] * dx),
                        float(ys[i] + costat * sortides[i] * dy),
                        math.radians(graus),
                        costat,
                        float(centrat[i]),
                    )
                )
    if not trobades:
        return None
    # La ratlla més alta; dins del seu gruix, la recta que passa més pel mig.
    dalt = min(linia.y for linia in trobades)
    millor = max(
        (linia for linia in trobades if linia.y - dalt < 0.16 * e.semi_major),
        key=lambda linia: linia.forca,
    )
    fina = _afina(gris, millor, vora, llarg)
    return replace(fina, x=fina.x * gris.factor, y=fina.y * gris.factor)


def _afina(gris: _Gris, linia: _Linia, vora: int, llarg: int) -> _Linia:
    """La recta es refà pel mig del que és fosc al llarg d'ella."""
    angle, ox, oy = linia.angle, linia.x, linia.y
    t = linia.cap * np.arange(4.0, llarg, 2)
    desviacions = np.arange(-7.0, 8.0)
    for _ in range(3):
        dx, dy = math.cos(angle), math.sin(angle)
        nx, ny = -dy, dx
        x = ox + dx * t[:, None] + nx * desviacions
        y = oy + dy * t[:, None] + ny * desviacions
        pesos = np.maximum(0.0, gris.fosc(x, y, nx, ny, vora) - _CONTRAST_PUNT)
        total = pesos.sum(axis=1)
        bons = total > 0
        if bons.sum() < 10:
            break
        centres = (pesos[bons] @ desviacions) / total[bons]
        tb = t[bons]
        mt, mo = tb.mean(), centres.mean()
        pendent = float(((tb - mt) @ (centres - mo)) / ((tb - mt) @ (tb - mt)))
        pas = float(mo - pendent * mt)
        ox, oy = ox + nx * pas, oy + ny * pas
        angle += math.atan(pendent)
    return replace(linia, x=ox, y=oy, angle=angle)


def detecta_goma(rgb: np.ndarray, moneda: Ellipse) -> tuple[Punt, Punt] | None:
    """Dos punts de la línia de la goma, un a cada costat, o None si no se'n veu cap de clara."""
    llums = llum(rgb)
    linies = [r for mida, vora in _PASSADES if (r := _passada(llums, moneda, mida, vora))]

    def iguals(a: _Linia, b: _Linia) -> bool:
        # Distància d'un contacte a l'altra recta: pot ser a l'altre costat.
        fora = abs(-math.sin(a.angle) * (b.x - a.x) + math.cos(a.angle) * (b.y - a.y))
        return fora < 0.07 * moneda.semi_major and abs(a.angle - b.angle) < math.radians(7)

    for linia in linies:
        if sum(iguals(linia, altra) for altra in linies) < _COINCIDENCIES_MINIMES:
            continue
        dx, dy = math.cos(linia.angle), math.sin(linia.angle)
        t = (moneda.x - linia.x) * dx + (moneda.y - linia.y) * dy
        px, py = linia.x + dx * t, linia.y + dy * t
        r = 0.8 * moneda.semi_major
        return (px - dx * r, py - dy * r), (px + dx * r, py + dy * r)
    return None
