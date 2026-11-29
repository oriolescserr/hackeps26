"""Troba la moneda quan el fons és goma negra: la moneda és el disc clar.

La goma en tapa un tros amb una vora recta, la línia de la goma. Es busca la taca clara
més gran, es tiren raigs fins a la vora i els punts es reparteixen: els que fan un
cercle són la moneda; els que queden per dins, en recta, són la goma.

Bessona de app/lib/profunditat/detecta_cercle.dart.
"""

from __future__ import annotations

import math

import cv2
import numpy as np

from .ellipse import Punt
from .imatge import llum, redueix
from .moneda import Cercle, ajusta_cercle

_COSTAT_REDUIT = 400
_RAIGS = 360
_CONTRAST_MINIM = 50.0


def detecta_moneda_clara(rgb: np.ndarray) -> tuple[np.ndarray, tuple[Punt, Punt]] | None:
    """Els punts de la vora de la moneda i els dos extrems de la goma."""
    alt, ample = rgb.shape[:2]
    k = max(1.0, max(ample, alt) / _COSTAT_REDUIT)
    llums = llum(rgb)
    reduida = redueix(llums, k)
    h, w = reduida.shape
    if w < 20 or h < 20:
        return None
    otsu = _otsu(reduida)
    if otsu is None:
        return None
    tall, fosc, clar = otsu
    if clar - fosc < _CONTRAST_MINIM:
        return None
    taca = _taca_mes_gran(reduida >= tall)
    if taca is None:
        return None
    area = int(taca.sum())
    # Massa petita per ser la moneda (o massa gran: és el fons).
    if area < 150 or area > 0.6 * w * h:
        return None

    punts = _vora_amb_raigs(llums, taca, k, (fosc + clar) / 2)
    if len(punts) < _RAIGS / 3:
        return None
    # El radi d'un disc de la mateixa àrea: la moneda en fa entre 1 i 1,7 vegades.
    radi_taca = math.sqrt(area / math.pi) * k
    tolerancia = max(1.5, 0.01 * radi_taca)
    cercle = _cercle_ransac(punts, radi_taca, tolerancia)
    if cercle is None:
        return None
    d = _distancies(punts, cercle)
    arc = punts[np.abs(d) <= tolerancia]
    goma = _recta(punts[d < -tolerancia], tolerancia)
    if goma is None or len(arc) < 12:
        return None
    (ax, ay), (bx, by) = goma
    if math.hypot(bx - ax, by - ay) < 0.3 * cercle.r:
        return None
    return arc, goma


def _otsu(v: np.ndarray) -> tuple[float, float, float] | None:
    """Llindar d'Otsu i la mitjana de cada costat. None si la imatge és plana."""
    histograma = np.bincount(np.clip(np.floor(v + 0.5).astype(int), 0, 255).ravel(), minlength=256)
    valors = np.arange(256) * histograma
    pes_fosc, suma_fosc = histograma.cumsum()[:255], valors.cumsum()[:255]
    pes_clar = histograma.sum() - pes_fosc
    bons = (pes_fosc > 0) & (pes_clar > 0)
    if not bons.any():
        return None
    pes_f, pes_c = np.where(bons, pes_fosc, 1), np.where(bons, pes_clar, 1)
    m_fosc, m_clar = suma_fosc / pes_f, (valors.sum() - suma_fosc) / pes_c
    entre = np.where(bons, pes_f * pes_c * (m_fosc - m_clar) ** 2, -1.0)
    t = int(entre.argmax())
    return t + 0.5, float(m_fosc[t]), float(m_clar[t])


def _taca_mes_gran(clara: np.ndarray) -> np.ndarray | None:
    """La taca clara més gran, amb els forats omplerts (relleu i reflexos)."""
    n, etiquetes, mides, _ = cv2.connectedComponentsWithStats(
        clara.astype(np.uint8), connectivity=4
    )
    if n < 2:
        return None
    taca = etiquetes == 1 + int(mides[1:, cv2.CC_STAT_AREA].argmax())
    # El que no és la taca i no toca la vora de la foto és un forat de la taca.
    _, fons = cv2.connectedComponents((~taca).astype(np.uint8), connectivity=4)
    vora = np.unique(np.concatenate([fons[0], fons[-1], fons[:, 0], fons[:, -1]]))
    return taca | ~np.isin(fons, vora[vora > 0])


def _vora_amb_raigs(llums: np.ndarray, taca: np.ndarray, k: float, mig: float) -> np.ndarray:
    """On cada raig surt de la taca, afinat a la foto sencera."""
    alt, ample = llums.shape
    h, w = taca.shape
    ys, xs = np.nonzero(taca)
    cx, cy = xs.mean() + 0.5, ys.mean() + 0.5
    punts = []
    for i in range(_RAIGS):
        dx, dy = math.cos(i * 2 * math.pi / _RAIGS), math.sin(i * 2 * math.pi / _RAIGS)
        t, vora = 0.0, False
        while True:
            x, y = math.floor(cx + dx * t), math.floor(cy + dy * t)
            if x < 0 or y < 0 or x >= w or y >= h:
                break  # el raig surt de la foto: la vora no es veu.
            if not taca[y, x]:
                vora = True
                break
            t += 0.5
        if not vora:
            continue
        # Afinat: el pas de clar a fosc més a prop del que ha dit la còpia reduïda.
        aprox, pas = t * k, 0.25
        s = np.arange(max(0.0, aprox - 3 * k), aprox + 3 * k + 1e-9, pas)
        x, y = cx * k + dx * s, cy * k + dy * s
        fora = (x < 0) | (y < 0) | (x > ample - 1) | (y > alt - 1)
        if fora.any():
            n = int(fora.argmax())
            s, x, y = s[:n], x[:n], y[:n]
        if len(s) < 2:
            continue
        x0 = np.clip(np.floor(x).astype(int), 0, ample - 2)
        y0 = np.clip(np.floor(y).astype(int), 0, alt - 2)
        fx, fy = np.clip(x - x0, 0, 1), np.clip(y - y0, 0, 1)
        v = (llums[y0, x0] * (1 - fx) + llums[y0, x0 + 1] * fx) * (1 - fy) + (
            llums[y0 + 1, x0] * (1 - fx) + llums[y0 + 1, x0 + 1] * fx
        ) * fy
        passos = np.flatnonzero((v[:-1] >= mig) & (v[1:] < mig))
        if not len(passos):
            continue
        creua = s[passos] + pas * (v[passos] - mig) / (v[passos] - v[passos + 1])
        millor = creua[np.abs(creua - aprox).argmin()]
        punts.append((cx * k + dx * millor, cy * k + dy * millor))
    return np.array(punts).reshape(-1, 2)


def _distancies(punts: np.ndarray, c: Cercle) -> np.ndarray:
    return np.hypot(punts[:, 0] - c.x, punts[:, 1] - c.y) - c.r


def _cercle_ransac(punts: np.ndarray, radi_taca: float, tolerancia: float) -> Cercle | None:
    """El cercle que passa per més punts, reajustat amb tots els seus punts."""

    def versemblant(c: Cercle) -> bool:
        return 0.9 * radi_taca <= c.r <= 1.8 * radi_taca  # fals també si no és un número

    aleatori = np.random.default_rng(1)
    millor, millors_dins = None, 0
    for _ in range(400):
        tria = aleatori.choice(len(punts), 3, replace=False)
        with np.errstate(invalid="ignore"):
            c = ajusta_cercle(punts[tria])
        if not versemblant(c):
            continue
        dins = int((np.abs(_distancies(punts, c)) <= tolerancia).sum())
        if dins > millors_dins:
            millor, millors_dins = c, dins
    for _ in range(2):
        if millor is None:
            return None
        bons = punts[np.abs(_distancies(punts, millor)) <= tolerancia]
        millor = ajusta_cercle(bons) if len(bons) >= 3 else None
    return millor if millor is not None and versemblant(millor) else None


def _recta(punts: np.ndarray, tolerancia: float) -> tuple[Punt, Punt] | None:
    """Recta per l'eix principal i els seus dos extrems. None si els punts no en fan cap."""
    bons = punts
    for volta in range(3):
        if len(bons) < 8:
            return None
        m = bons.mean(axis=0)
        d = bons - m
        sxx, sxy, syy = (d[:, 0] ** 2).sum(), (d[:, 0] * d[:, 1]).sum(), (d[:, 1] ** 2).sum()
        angle = 0.5 * math.atan2(2 * sxy, sxx - syy)
        u = np.array([math.cos(angle), math.sin(angle)])
        seguents = bons[np.abs(d @ np.array([-u[1], u[0]])) <= 2 * tolerancia]
        if len(seguents) == len(bons) or volta == 2:
            if len(seguents) < 8:
                return None
            llunys = (seguents - m) @ u
            a, b = m + u * llunys.min(), m + u * llunys.max()
            return (float(a[0]), float(a[1])), (float(b[0]), float(b[1]))
        bons = seguents
    return None
