"""Forma del JSON que lliurem als jutges, un per element.

Encara no sabem el format exacte que espera el corrector de Rodi. Quan el sapiguem,
només cal canviar aquest fitxer.
"""

from __future__ import annotations

from typing import Any


def resultat(element: str, tipus: str, dades: dict[str, Any]) -> dict[str, Any]:
    return {"element": element, "tipus": tipus, "resultat": dades}


def error(element: str, tipus: str, missatge: str) -> dict[str, Any]:
    return {"element": element, "tipus": tipus, "error": missatge}
