"""Compara els danys trobats amb les files anotades d'un vídeo.

Les files esperades són dades de Rodi: viuen a dades/, no al repositori. Mira zona, tipus
i instant; si el que hi ha dins de l'anella és un dany ho ha de dir una persona.
"""

from __future__ import annotations

import re
from dataclasses import dataclass
from typing import Any


@dataclass(frozen=True)
class Avaluacio:
    trobades: list[str]
    falten: list[str]
    prohibides: list[str]
    sense_fila: list[str]
    """Cap fila anotada: són falsos positius llevat que una persona hi vegi un dany."""
    max_falsos: int

    @property
    def passa(self) -> bool:
        return not self.falten and not self.prohibides and len(self.sense_fila) <= self.max_falsos


def segons(foto: str) -> float:
    m = re.search(r"_t(\d+\.\d)\.jpg$", foto)
    if m is None:
        raise ValueError(f"El nom de la foto no diu l'instant: {foto}")
    return float(m[1])


def _coincideix(dany: dict[str, Any], fila: dict[str, Any]) -> bool:
    inici, fi = fila["segons"]
    return (
        dany["zona"] == fila["zona"]
        and dany["tipus"] in fila["tipus"]
        and inici - 1 <= segons(dany["foto"]) <= fi + 1
    )


def avalua(danys: list[dict[str, Any]], esperat: dict[str, Any]) -> Avaluacio:
    def lliga(dany: dict[str, Any], grup: str) -> bool:
        return any(_coincideix(dany, f) for f in esperat[grup])

    def nom(dany: dict[str, Any]) -> str:
        return f"{dany['tipus']} · {dany['zona']} · {segons(dany['foto'])} s"

    trobades, falten = [], []
    for f in esperat["obligatories"]:
        (trobades if any(_coincideix(d, f) for d in danys) else falten).append(f["nom"])
    return Avaluacio(
        trobades,
        falten,
        [nom(d) for d in danys if lliga(d, "prohibides")],
        [
            nom(d)
            for d in danys
            if not any(lliga(d, g) for g in ("obligatories", "neutres", "prohibides"))
        ],
        esperat["max_falsos"],
    )
