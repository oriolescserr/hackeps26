"""Rutes /api que fan servir els mòbils i la pàgina del taller."""

from __future__ import annotations

from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Request
from pydantic import BaseModel

from ..dades import RepositoriVehicles
from ..flanc import llegeix_text
from ..informe import genera_informe
from ..model import DadesFlanc, Informe, Pneumatic, Posicio, Vehicle

router = APIRouter()


def _repositori(request: Request) -> RepositoriVehicles:
    return request.app.state.repositori


Repositori = Annotated[RepositoriVehicles, Depends(_repositori)]


def _vehicle_o_404(vehicle: Vehicle | None) -> Vehicle:
    if vehicle is None:
        raise HTTPException(status_code=404, detail="Aquest vehicle no existeix.")
    return vehicle


@router.get("/vehicles")
def llista_vehicles(repositori: Repositori, matricula: str | None = None) -> list[Vehicle]:
    """Els vehicles més recents. Amb ?matricula= dos mòbils troben el mateix cotxe."""
    return repositori.llista(matricula=matricula)


@router.get("/vehicles/{id}")
def obte_vehicle(id: str, repositori: Repositori) -> Vehicle:
    return _vehicle_o_404(repositori.obte(id))


@router.put("/vehicles/{id}")
def desa_vehicle(id: str, vehicle: Vehicle, repositori: Repositori) -> Vehicle:
    if vehicle.id != id:
        raise HTTPException(status_code=400, detail="L'id de la ruta i el del cos no coincideixen.")
    return repositori.desa(vehicle)


@router.put("/vehicles/{id}/pneumatics/{posicio}")
def desa_pneumatic(
    id: str, posicio: Posicio, pneumatic: Pneumatic, repositori: Repositori
) -> Vehicle:
    return _vehicle_o_404(repositori.desa_pneumatic(id, posicio, pneumatic))


@router.get("/vehicles/{id}/informe")
def informe(id: str, repositori: Repositori) -> Informe:
    return genera_informe(_vehicle_o_404(repositori.obte(id)))


class TextFlanc(BaseModel):
    text: str


@router.post("/flanc/text")
def interpreta_text(cos: TextFlanc) -> DadesFlanc:
    """Les regles del Nivell 1 al servidor: per comparar amb el que ha llegit el mòbil."""
    return llegeix_text(cos.text)
