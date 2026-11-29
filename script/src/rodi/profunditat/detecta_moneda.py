"""Troba sola la moneda d'1 € a la foto, també si està inclinada.

La goma i la plata no tenen color; l'anell de fora és daurat. Les dues vores d'aquest
anell han de ser el mateix oval a dues mides, amb una proporció fixa. Si no hi ha dos
arcs nets que ho compleixin, no es proposa res.

Bessona de app/lib/profunditat/detecta_moneda.dart.
"""

from __future__ import annotations

import math
from dataclasses import dataclass

import numpy as np

from .ellipse import Ellipse, ajusta_ellipses
from .imatge import arrodoneix, redueix, suavitza

_PASSADES = ((450, 2.0), (360, 2.0), (450, 1.2), (300, 1.2), (540, 2.0))
"""Costat curt de la còpia reduïda i contrast mínim d'una vora."""

_SECTORS = 72
_COINCIDENCIES_MINIMES = 2
_OR_MINIM, _OR_SOBRE_CENTRE = 14.0, 4.0
_ANELL_MINIM, _ANELL_MAXIM = 1.33, 1.48
"""Radi de fora dividit pel de dins de l'anell, amb marge."""


@dataclass(frozen=True)
class _Vores:
    """Píxels de vora i la direcció cap on la foto es torna més daurada."""

    punts: np.ndarray
    dir: np.ndarray


@dataclass(frozen=True)
class _Suport:
    punts: np.ndarray
    cobertura: float


def _daurat(rgb: np.ndarray, k: float) -> np.ndarray:
    """Com de daurat és cada píxel, en una còpia reduïda i una mica suavitzada."""
    r, g, b = (redueix(rgb[..., i], k) for i in range(3))
    return suavitza((r - b) / (r + g + b + 60) * 400, (1, 4, 6, 4, 1))


def _tracos(d: np.ndarray, contrast: float) -> list[_Vores]:
    """Vores primes agrupades en traços seguits. Els curts són gra de la goma."""
    h, w = d.shape
    gx, gy = np.zeros_like(d), np.zeros_like(d)
    gx[1:-1, 1:-1] = (
        (d[:-2, 2:] + 2 * d[1:-1, 2:] + d[2:, 2:]) - (d[:-2, :-2] + 2 * d[1:-1, :-2] + d[2:, :-2])
    ) / 8
    gy[1:-1, 1:-1] = (
        (d[2:, :-2] + 2 * d[2:, 1:-1] + d[2:, 2:]) - (d[:-2, :-2] + 2 * d[:-2, 1:-1] + d[:-2, 2:])
    ) / 8
    m = np.hypot(gx, gy)
    dins = np.zeros(d.shape, bool)
    dins[3 : h - 3, 3 : w - 3] = True
    ys, xs = np.nonzero(dins & (m > contrast))
    mod = m[ys, xs]
    ux, uy = gx[ys, xs] / mod, gy[ys, xs] / mod
    davant = m[arrodoneix(ys + uy), arrodoneix(xs + ux)]
    darrere = m[arrodoneix(ys - uy), arrodoneix(xs - ux)]
    prima = (mod >= davant) & (mod > darrere)
    ys, xs, ux, uy = ys[prima], xs[prima], ux[prima], uy[prima]

    # Índex de cada píxel de vora, per trobar-ne les veïnes.
    on = {(y, x): i for i, (y, x) in enumerate(zip(ys.tolist(), xs.tolist(), strict=True))}
    lx, ly, lux, luy = xs.tolist(), ys.tolist(), ux.tolist(), uy.tolist()
    veins = [(a, b) for a in (-1, 0, 1) for b in (-1, 0, 1) if (a, b) != (0, 0)]
    vistes = [False] * len(lx)
    tracos = []
    for inici in range(len(lx)):
        if vistes[inici]:
            continue
        vistes[inici] = True
        traco, pendents = [], [inici]
        while pendents:
            i = pendents.pop()
            traco.append(i)
            for dy, dx in veins:
                j = on.get((ly[i] + dy, lx[i] + dx))
                if j is not None and not vistes[j] and lux[i] * lux[j] + luy[i] * luy[j] > 0.85:
                    vistes[j] = True
                    pendents.append(j)
        t = np.array(traco)
        if max(np.ptp(xs[t]), np.ptp(ys[t])) >= 14:
            tracos.append(
                _Vores(
                    np.column_stack([xs[t], ys[t]]).astype(float),
                    np.column_stack([ux[t], uy[t]]),
                )
            )
    return tracos


def _suport(vores: _Vores, e: Ellipse, tolerancia: float, sentit: int) -> _Suport:
    """Les vores que ressegueixen l'oval amb el daurat al costat que toca.

    `sentit` és 1 si el daurat és cap enfora (vora de dins) i -1 si és cap endins.
    """
    c, s = math.cos(e.angle), math.sin(e.angle)
    a2, b2 = e.semi_major**2, e.semi_menor**2
    d = vores.punts - (e.x, e.y)
    a_prop = (np.abs(d) <= e.semi_major + tolerancia).all(axis=1)
    punts, dir, d = vores.punts[a_prop], vores.dir[a_prop], d[a_prop]
    p, q = d[:, 0] * c + d[:, 1] * s, -d[:, 0] * s + d[:, 1] * c
    f = p * p / a2 + q * q / b2 - 1
    gp, gq = 2 * p / a2, 2 * q / b2
    g = np.hypot(gp, gq) + 1e-12
    nx, ny = (gp * c - gq * s) / g, (gp * s + gq * c) / g
    bo = (np.abs(f) / g < tolerancia) & (sentit * (nx * dir[:, 0] + ny * dir[:, 1]) > 0.93)
    t = np.arctan2(q[bo] / e.semi_menor, p[bo] / e.semi_major)
    sectors = np.floor((t + math.pi) / (2 * math.pi) * _SECTORS).astype(int) % _SECTORS
    return _Suport(punts[bo], len(np.unique(sectors)) / _SECTORS)


def _mida(e: Ellipse, curt: int) -> bool:
    """La vora de dins d'una moneda que es veu prou gran per mesurar-hi."""
    return 0.085 * curt < e.semi_major < 0.31 * curt and e.proporcio > 0.5


def _anell_daurat(d: np.ndarray, dins: Ellipse, anell: float) -> bool:
    """El forat d'un pneumàtic també fa dos ovals, però entre ells hi ha goma."""
    h, w = d.shape
    vora = dins.punts(np.arange(_SECTORS) * 2 * math.pi / _SECTORS)

    def mediana(k: float) -> float:
        p = arrodoneix((dins.x, dins.y) + (vora - (dins.x, dins.y)) * k)
        bons = (p >= 0).all(axis=1) & (p[:, 0] < w) & (p[:, 1] < h)
        valors = np.sort(d[p[bons, 1], p[bons, 0]])
        return float(valors[len(valors) // 2]) if len(valors) else 0.0

    daurat = mediana((1 + anell) / 2)
    return daurat >= _OR_MINIM and daurat - mediana(0.8) >= _OR_SOBRE_CENTRE


def _prova(vores: _Vores, llavor: np.ndarray, curt: int) -> tuple[Ellipse, Ellipse, float] | None:
    """Parteix d'un traç que podria ser la vora de dins, hi busca la de fora i les ajusta."""
    ajust = ajusta_ellipses([llavor])
    if ajust is None or not _mida(ajust[0], curt):
        return None
    dins = ajust[0]
    for tolerancia in (2.5, 2.0, 1.5):
        s = _suport(vores, dins, tolerancia, 1)
        if len(s.punts) < 25:
            return None
        ajust = ajusta_ellipses([s.punts])
        if ajust is None or not _mida(ajust[0], curt):
            return None
        dins = ajust[0]
    punts_dins = _suport(vores, dins, 1.5, 1)
    if punts_dins.cobertura < 0.25:
        return None

    punts_fora: _Suport | None = None
    for i in range(6):
        s = _suport(vores, dins.eixos(1.36 + 0.02 * i), 2.5, -1)
        millor = punts_fora.cobertura if punts_fora else 0.0
        if len(s.punts) >= 20 and s.cobertura > millor:
            punts_fora = s
    if punts_fora is None:
        return None

    for tolerancia in (2.0, 1.5, 1.5):
        ajust = ajusta_ellipses([punts_dins.punts, punts_fora.punts])
        if ajust is None:
            return None
        dins, fora = ajust
        punts_dins = _suport(vores, dins, tolerancia, 1)
        punts_fora = _suport(vores, fora, tolerancia, -1)
        if len(punts_dins.punts) < 20 or len(punts_fora.punts) < 20:
            return None

    anell = fora.semi_major / dins.semi_major
    ci, co = punts_dins.cobertura, punts_fora.cobertura
    if not _mida(dins, curt) or not _ANELL_MINIM < anell < _ANELL_MAXIM:
        return None
    if ci < 0.4 or co < 0.25 or ci + co < 0.72:
        return None
    return dins, fora, ci + co


def _passada(rgb: np.ndarray, costat: int, contrast: float) -> tuple[Ellipse, float] | None:
    """La millor moneda d'una passada, amb la vora de fora en píxels de la foto."""
    k = max(1.0, min(rgb.shape[:2]) / costat)
    d = _daurat(rgb, k)
    curt = min(d.shape)
    tracos = _tracos(d, contrast)
    if not tracos:
        return None
    vores = _Vores(
        np.concatenate([t.punts for t in tracos]), np.concatenate([t.dir for t in tracos])
    )
    llargs = [t.punts for t in tracos if len(t.punts) >= 30]
    candidats = sorted(llargs, key=len, reverse=True)[:40]
    mitjos = [t.mean(axis=0) for t in candidats]
    # La vora pot estar partida pel dit o un reflex: també per parelles.
    llavors = candidats + [
        np.concatenate([candidats[i], candidats[j]])
        for i in range(len(candidats))
        for j in range(i + 1, len(candidats))
        if np.hypot(*(mitjos[i] - mitjos[j])) < curt / 3
    ]

    millor: tuple[Ellipse, float] | None = None
    for llavor in llavors:
        r = _prova(vores, llavor, curt)
        if r is None or r[2] <= (millor[1] if millor else 0.0):
            continue
        dins, fora, vist = r
        if _anell_daurat(d, dins, fora.semi_major / dins.semi_major):
            millor = (fora, vist)
    return (millor[0].escalada(k), millor[1]) if millor else None


def _coincideixen(a: Ellipse, b: Ellipse) -> bool:
    marge = 0.08 * a.semi_major
    return (
        math.hypot(a.x - b.x, a.y - b.y) < marge
        and abs(a.semi_major - b.semi_major) < marge
        and abs(a.proporcio - b.proporcio) < 0.1
    )


def detecta_moneda(rgb: np.ndarray) -> Ellipse | None:
    """La vora de fora de la moneda, en píxels de la foto, o None si no n'hi ha cap de clara."""
    trobades = [r for passada in _PASSADES if (r := _passada(rgb, *passada))]
    # Guanya l'oval que més passades repeteixen, ponderat per quant se'n veu.
    millor, suport = None, 0.0
    repetides = []
    for e, _ in trobades:
        iguals = [pes for altra, pes in trobades if _coincideixen(e, altra)]
        if len(iguals) < _COINCIDENCIES_MINIMES:
            continue
        repetides.append(e)
        if sum(iguals) > suport:
            millor, suport = e, sum(iguals)
    if millor is None:
        return None
    # Si dos grups de passades en veuen mides diferents, la foto no la determina.
    dubtosa = any(
        abs(e.semi_major - millor.semi_major) > 0.1 * millor.semi_major for e in repetides
    )
    return None if dubtosa else millor
