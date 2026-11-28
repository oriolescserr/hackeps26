"""Model del contracte: el JSON que intercanvien el mòbil i l'ordinador.

La definició viva és contracte/vehicle.exemple.json. Qualsevol canvi aquí s'ha de
fer també a app/lib/contracte/model.dart (vegeu contracte/README.md).
"""

from __future__ import annotations

import re
from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator

VERSIO_CONTRACTE = 1

Posicio = Literal["DE", "DD", "PE", "PD"]
POSICIONS: tuple[Posicio, ...] = ("DE", "DD", "PE", "PD")
NOMS_POSICIO: dict[Posicio, str] = {
    "DE": "davanter esquerre",
    "DD": "davanter dret",
    "PE": "posterior esquerre",
    "PD": "posterior dret",
}

Origen = Literal["ocr", "corregit", "manual", "foto"]
Estat = Literal["correcte", "planificar", "canviar", "illegal", "sense_dades"]

_UUID = r"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"


def normalitza_matricula(text: str) -> str:
    return re.sub(r"[\s-]", "", text).upper()


class Model(BaseModel):
    # Un camp desconegut és un error: avisa de seguida si l'app i el servidor divergeixen.
    model_config = ConfigDict(extra="forbid")


# ---- Nivells 1 i 2: el que diu el flanc ----


class Mida(Model):
    amplada: int
    perfil: int
    construccio: str
    llanta: int


class Carrega(Model):
    index: int
    kg: int


class Velocitat(Model):
    codi: str
    kmh: int


class Dot(Model):
    setmana: int = Field(ge=1, le=53)
    any: int
    edat_anys: int


class DadesFlanc(Model):
    marca: str | None = None
    mida: Mida | None = None
    carrega: Carrega | None = None
    velocitat: Velocitat | None = None
    dot: Dot | None = None
    extres: list[str] = Field(default_factory=list)
    avisos: list[str] = Field(default_factory=list)


# ---- Nivell 3: profunditat del dibuix ----


class Profunditat(Model):
    interior: float | None = Field(default=None, ge=0, le=20)
    centre: float | None = Field(default=None, ge=0, le=20)
    exterior: float | None = Field(default=None, ge=0, le=20)

    def minima(self) -> float | None:
        valors = [v for v in (self.interior, self.centre, self.exterior) if v is not None]
        return min(valors) if valors else None


# ---- El vehicle ----


class Origens(Model):
    flanc: Origen | None = None
    profunditat: Origen | None = None


class Pneumatic(Model):
    flanc: DadesFlanc | None = None
    text_ocr: str | None = None
    profunditat_mm: Profunditat | None = None
    origen: Origens = Field(default_factory=Origens)


class Dany(Model):
    zona: str
    tipus: str
    origen: Literal["manual", "detector"] = "manual"
    confianca: float | None = Field(default=None, ge=0, le=1)
    # Camí de la foto al mòbil. El servidor només el guarda; la imatge no hi puja.
    foto: str | None = None


class Vehicle(Model):
    versio_contracte: Literal[1] = VERSIO_CONTRACTE
    id: str = Field(pattern=_UUID)
    matricula: str = Field(min_length=1, max_length=15)
    creat: datetime | None = None
    actualitzat: datetime | None = None
    pneumatics: dict[Posicio, Pneumatic] = Field(default_factory=dict)
    danys: list[Dany] = Field(default_factory=list)

    @field_validator("matricula")
    @classmethod
    def _matricula(cls, valor: str) -> str:
        return normalitza_matricula(valor)


# ---- Nivell 4: l'informe (calculat, no es desa) ----


class InformePneumatic(Model):
    profunditat_minima_mm: float | None
    estat: Estat
    avisos: list[str] = Field(default_factory=list)


class Informe(Model):
    vehicle_id: str
    matricula: str
    estat_general: Estat
    pneumatics: dict[Posicio, InformePneumatic]
    falten: list[Posicio]
    recomanacions: list[str]
