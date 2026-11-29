"""Un analitzador per cada tipus d'element que ens poden passar els jutges.

Per afegir-ne un: escriviu una funció que rebi l'element (una ruta, o el text en el
cas de `text`) i torni un dict, i afegiu-la a ANALITZADORS i EXTENSIONS. El script
de correcció, la gestió d'errors i el format de sortida ja funcionen sols.
"""

from __future__ import annotations

import os
from collections.abc import Callable
from pathlib import Path
from typing import Any

from ..danys import detecta_danys
from ..flanc import llegeix_text
from ..profunditat.mesura import EXTENSIONS as _IMATGES
from ..profunditat.mesura import elements_de_carpeta, mesura_element, resum

Analitzador = Callable[[str], dict[str, Any]]


def _text(element: str) -> dict[str, Any]:
    """Nivell 1. Accepta un .txt o el text mateix."""
    text = Path(element).read_text(encoding="utf-8") if os.path.isfile(element) else element
    return llegeix_text(text).model_dump(mode="json")


def _flanc(element: str) -> dict[str, Any]:
    """Nivell 2. OpenCV i Tesseract només es carreguen si cal."""
    from ..flanc.ocr import llegeix_imatge

    lectura = llegeix_imatge(Path(element))
    return {**lectura.dades.model_dump(mode="json"), "text_ocr": lectura.text}


def _profunditat(element: str) -> dict[str, Any]:
    """Nivell 3. L'element és un pneumàtic: una foto, una carpeta o `carpeta/prefix`."""
    return resum(mesura_element(Path(element)))


def _danys(element: str) -> dict[str, Any]:
    """Nivell 5."""
    return {"danys": [d.model_dump(mode="json") for d in detecta_danys(Path(element))]}


ANALITZADORS: dict[str, Analitzador] = {
    "text": _text,
    "flanc": _flanc,
    "profunditat": _profunditat,
    "danys": _danys,
}

EXTENSIONS: dict[str, frozenset[str]] = {
    "text": frozenset({".txt"}),
    "flanc": _IMATGES,
    "profunditat": _IMATGES,
    "danys": frozenset({".mp4", ".mov", ".avi", ".mkv"}),
}
"""Quins fitxers es fan servir quan l'element és una carpeta."""

AGRUPADORS: dict[str, Callable[[Path], list[str]]] = {"profunditat": elements_de_carpeta}
"""Els tipus on un element pot ser més d'un fitxer: de la carpeta als elements."""
