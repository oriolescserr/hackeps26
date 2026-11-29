"""Script de correcció: rep elements (imatges, vídeos o text) i torna un JSON per element.

Un element que falla torna un JSON amb `error`; mai atura la resta.
"""

from __future__ import annotations

import json
import os
from collections.abc import Iterable, Iterator
from pathlib import Path
from typing import Any

from . import format_rodi
from .analitzadors import AGRUPADORS, ANALITZADORS, EXTENSIONS


def expandeix(tipus: str, elements: Iterable[str]) -> Iterator[str]:
    """Les carpetes es converteixen en els seus fitxers del tipus que toca."""
    for element in elements:
        if os.path.isdir(element) and tipus in AGRUPADORS:
            yield from AGRUPADORS[tipus](Path(element))
        elif os.path.isdir(element):
            for fitxer in sorted(Path(element).iterdir()):
                if fitxer.suffix.lower() in EXTENSIONS[tipus]:
                    yield str(fitxer)
        else:
            yield element


def analitza(tipus: str, element: str) -> dict[str, Any]:
    try:
        return format_rodi.resultat(element, tipus, ANALITZADORS[tipus](element))
    except Exception as e:  # un element dolent no atura la correcció
        return format_rodi.error(element, tipus, f"{type(e).__name__}: {e}")


def corregeix(tipus: str, elements: Iterable[str], sortida: Path | None = None) -> Iterator[str]:
    """Torna una línia JSON per element. Amb `sortida`, també desa un .json per element."""
    if sortida:
        sortida.mkdir(parents=True, exist_ok=True)
    for i, element in enumerate(expandeix(tipus, elements), start=1):
        linia = json.dumps(analitza(tipus, element), ensure_ascii=False)
        if sortida:
            nom = f"element-{i:03d}"
            if tipus in AGRUPADORS or os.path.isfile(element):
                nom = Path(element).stem or nom
            (sortida / f"{nom}.json").write_text(linia + "\n", encoding="utf-8")
        yield linia
