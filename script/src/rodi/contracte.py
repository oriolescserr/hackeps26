"""Taules compartides amb l'app. Es llegeixen de contracte/taules.json, l'única font."""

from __future__ import annotations

import json
from dataclasses import dataclass
from functools import cache
from typing import Any

from .config import DIR_CONTRACTE


@dataclass(frozen=True)
class Taules:
    index_carrega_kg: dict[int, int]
    index_velocitat_kmh: dict[str, int]
    llindars_profunditat_mm: dict[str, float]
    marques: tuple[str, ...]
    models: dict[str, str]
    """Model → marca (EfficientGrip → Goodyear)."""
    extres: dict[str, tuple[str, ...]]
    mides_habituals: frozenset[str]
    """Mides del mercat espanyol ("205/55 R16"), per desfer dubtes de l'OCR."""
    danys: dict[str, Any]
    """Classes, peces, zones i llindars de la volta de 360° (Nivell 5)."""


@cache
def taules() -> Taules:
    dades = json.loads((DIR_CONTRACTE / "taules.json").read_text(encoding="utf-8"))
    return Taules(
        index_carrega_kg={int(k): v for k, v in dades["index_carrega_kg"].items()},
        index_velocitat_kmh=dict(dades["index_velocitat_kmh"]),
        llindars_profunditat_mm=dict(dades["llindars_profunditat_mm"]),
        marques=tuple(dades["marques"]),
        models=dict(dades["models"]),
        extres={nom: tuple(patrons) for nom, patrons in dades["extres"].items()},
        mides_habituals=frozenset(dades["mides_habituals"]),
        danys=dades["danys"],
    )
