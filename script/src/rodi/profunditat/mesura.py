"""Nivell 3: d'una o més fotos d'un pneumàtic als mil·límetres de cada zona.

Protocol: una foto per zona (interior, centre i exterior), amb una moneda d'1 € dreta
dins la ranura. La zona surt del nom del fitxer.
"""

from __future__ import annotations

import re
import unicodedata
from collections import defaultdict
from collections.abc import Iterable
from dataclasses import dataclass
from pathlib import Path
from statistics import fmean, median

import numpy as np

from .moneda import DIAMETRES_MM, MesuraMoneda, mesura_inclinada, profunditat_des_de_punts

ZONES = ("interior", "centre", "exterior")
EXTENSIONS = frozenset({".jpg", ".jpeg", ".png", ".webp", ".bmp", ".tif", ".tiff"})

_NOMS_ZONA = {
    "interior": "interior",
    "int": "interior",
    "centre": "centre",
    "central": "centre",
    "centro": "centre",
    "mig": "centre",
    "exterior": "exterior",
    "ext": "exterior",
}
_COSTAT_MAXIM = 2400
"""La mateixa mida que fa servir l'app."""

_ERROR_MAXIM_MM = 0.3
_FONDARIA_MM = (-0.3, 12.0)
_DIAMETRE_MINIM_PX = 300


class SenseMesura(ValueError):
    """La foto no deixa veure prou clares la moneda i la goma."""


# --- Una foto ---------------------------------------------------------------------


def mesura_rgb(rgb: np.ndarray, diametre_mm: float = DIAMETRES_MM["1€"]) -> MesuraMoneda:
    """Troba sola la moneda i la goma. Si no es veuen clares, no s'inventa cap número."""
    from .detecta_cercle import detecta_moneda_clara
    from .detecta_goma import detecta_goma
    from .detecta_moneda import detecta_moneda

    clara = detecta_moneda_clara(rgb)
    if clara is not None:
        mesura = profunditat_des_de_punts(*clara, diametre_mm)
        if _versemblant(mesura) and 2 * mesura.cercle.r >= _DIAMETRE_MINIM_PX:
            return mesura
    vora = detecta_moneda(rgb)
    if vora is None:
        raise SenseMesura("No s'ha trobat la moneda.")
    goma = detecta_goma(rgb, vora)
    if goma is None:
        raise SenseMesura("S'ha trobat la moneda però no la línia de la goma.")
    mesura = mesura_inclinada(vora, goma, diametre_mm)
    if not _versemblant(mesura):
        raise SenseMesura("La mesura trobada no és possible.")
    return mesura


def _versemblant(m: MesuraMoneda) -> bool:
    minim, maxim = _FONDARIA_MM
    return m.error_ajust_mm <= _ERROR_MAXIM_MM and minim <= m.profunditat_mm <= maxim


def obre_rgb(cami: Path) -> np.ndarray:
    """La foto ben orientada i, com a l'app, de 2400 px com a molt."""
    import cv2

    bgr = cv2.imread(str(cami), cv2.IMREAD_COLOR)
    if bgr is None:
        raise ValueError(f"No s'ha pogut obrir la imatge {cami}.")
    k = _COSTAT_MAXIM / max(bgr.shape[:2])
    if k < 1:
        bgr = cv2.resize(bgr, None, fx=k, fy=k, interpolation=cv2.INTER_AREA)
    return cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)


# --- Un pneumàtic -----------------------------------------------------------------


@dataclass(frozen=True)
class FotoZona:
    cami: Path
    zona: str | None
    mesura: MesuraMoneda | None
    avis: str | None = None


def zona_i_pneumatic(nom: str) -> tuple[str | None, str]:
    """`roda1_interior` és la zona interior del pneumàtic `roda1`."""
    net = unicodedata.normalize("NFKD", nom).encode("ascii", "ignore").decode().lower()
    parts = re.split(r"[^a-z0-9]+", net)
    zones = {_NOMS_ZONA[p] for p in parts if p in _NOMS_ZONA}
    if len(zones) != 1:
        return None, nom
    # El número després de la zona compta les fotos d'aquella zona: `centre_2`.
    i = next(i for i, p in enumerate(parts) if p in _NOMS_ZONA)
    resta = parts[:i] + [p for p in parts[i + 1 :] if not p.isdigit()]
    return zones.pop(), "_".join(p for p in resta if p)


def fotos_de(carpeta: Path) -> list[Path]:
    return sorted(f for f in carpeta.iterdir() if f.suffix.lower() in EXTENSIONS)


def elements_de_carpeta(carpeta: Path) -> list[str]:
    """Un element per pneumàtic: una subcarpeta, o les fotos soltes amb el mateix prefix."""
    elements = [str(d) for d in sorted(carpeta.iterdir()) if d.is_dir() and fotos_de(d)]
    vistos: set[str] = set()
    for foto in fotos_de(carpeta):
        zona, pneumatic = zona_i_pneumatic(foto.stem)
        # Sense prefix (interior.jpg, centre.jpg...), la carpeta és el pneumàtic.
        element = str(foto) if zona is None else str(carpeta / pneumatic if pneumatic else carpeta)
        if element not in vistos:
            vistos.add(element)
            elements.append(element)
    return elements


def fotos_element(element: Path) -> list[Path]:
    """Les fotos d'un element: la foto, la carpeta o el prefix `carpeta/roda1`."""
    if element.is_file():
        return [element]
    if element.is_dir():
        directes = fotos_de(element)
        # `carpeta/` amb interior.jpg, centre.jpg... i prou és un sol pneumàtic.
        sense_prefix = [f for f in directes if zona_i_pneumatic(f.stem)[1] == ""]
        return sense_prefix or directes
    if element.parent.is_dir():
        return [
            f
            for f in fotos_de(element.parent)
            if (z := zona_i_pneumatic(f.stem))[0] is not None and z[1] == element.name
        ]
    return []


def mesura_element(element: Path, diametre_mm: float = DIAMETRES_MM["1€"]) -> list[FotoZona]:
    camins = fotos_element(element)
    if not camins:
        raise ValueError(f"No hi ha cap foto a {element}.")
    zones = [zona_i_pneumatic(c.stem)[0] for c in camins]
    avis = None
    if len(camins) == len(ZONES) and not any(zones):
        zones = list(ZONES)
        avis = "Zona pel nom dels fitxers en ordre: interior, centre i exterior."
    fotos = []
    for cami, zona in zip(camins, zones, strict=True):
        try:
            mesura = mesura_rgb(obre_rgb(cami), diametre_mm)
            fotos.append(FotoZona(cami, zona, mesura, avis))
        except ValueError as e:
            fotos.append(FotoZona(cami, zona, None, str(e)))
    return fotos


def resum(fotos: Iterable[FotoZona]) -> dict:
    """El JSON d'un pneumàtic. `profunditat_mm` té la forma del contracte."""
    fotos = list(fotos)
    if all(f.mesura is None for f in fotos):
        raise SenseMesura("; ".join(f"{f.cami.name}: {f.avis}" for f in fotos))
    per_zona: dict[str, list[float]] = defaultdict(list)
    totes = []
    for f in fotos:
        if f.mesura is not None:
            mm = max(0.0, f.mesura.profunditat_mm)
            totes.append(mm)
            if f.zona is not None:
                per_zona[f.zona].append(mm)
    zones = {z: round(median(per_zona[z]), 2) if per_zona[z] else None for z in ZONES}
    mesurades = [mm for mm in zones.values() if mm is not None]
    return {
        "profunditat_mm": zones,
        "mitjana_mm": round(fmean(mesurades or totes), 2),
        "fotos": [
            {
                "foto": f.cami.name,
                "zona": f.zona,
                "profunditat_mm": None
                if f.mesura is None
                else round(max(0.0, f.mesura.profunditat_mm), 2),
                "avis": f.avis,
            }
            for f in fotos
        ],
    }
