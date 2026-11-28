"""Nivell 4: de les dades dels quatre pneumàtics a l'informe per al client.

Funció pura: rep un vehicle i torna un informe. Els llindars del semàfor surten de
contracte/taules.json. La resta de constants són convencions de taller: cal
confirmar-les amb Rodi.
"""

from __future__ import annotations

from typing import Literal

from ..contracte import taules
from ..model import (
    POSICIONS,
    Estat,
    Informe,
    InformePneumatic,
    Pneumatic,
    Posicio,
    Profunditat,
    Vehicle,
)

DIFERENCIA_ALINEACIO_MM = 1.0
"""Diferència entre interior i exterior a partir de la qual cal revisar l'alineació."""

DIFERENCIA_PRESSIO_MM = 0.8
"""Diferència entre el centre i els costats que fa pensar en una pressió incorrecta."""

EDAT_AVIS_ANYS = 6

EIXOS: dict[str, tuple[Posicio, Posicio]] = {"davanter": ("DE", "DD"), "posterior": ("PE", "PD")}

_GRAVETAT: dict[Estat, int] = {
    "sense_dades": 0,
    "correcte": 1,
    "planificar": 2,
    "canviar": 3,
    "illegal": 4,
}


def estat_profunditat(mm: float | None) -> Estat:
    if mm is None:
        return "sense_dades"
    llindars = taules().llindars_profunditat_mm
    if mm < llindars["illegal"]:
        return "illegal"
    if mm < llindars["canviar"]:
        return "canviar"
    if mm < llindars["planificar"]:
        return "planificar"
    return "correcte"


def genera_informe(vehicle: Vehicle) -> Informe:
    p = vehicle.pneumatics
    recomanacions: list[str] = []
    for nom, posicions in EIXOS.items():
        recomanacions += _recomanacions_eix(nom, [p[pos] for pos in posicions if pos in p])
    if any(_pressio(pn.profunditat_mm) for pn in p.values()):
        recomanacions.append("Revisar la pressió dels pneumàtics.")

    informes = {pos: _informe_pneumatic(pn) for pos, pn in p.items()}
    falten = [pos for pos in POSICIONS if pos not in p]
    estat_general = max(
        (i.estat for i in informes.values()), key=_GRAVETAT.__getitem__, default="sense_dades"
    )
    if not recomanacions and not falten and estat_general == "correcte":
        recomanacions.append("Tots els pneumàtics estan en bon estat.")

    return Informe(
        vehicle_id=vehicle.id,
        matricula=vehicle.matricula,
        estat_general=estat_general,
        pneumatics=informes,
        falten=falten,
        recomanacions=recomanacions,
    )


def _minima(p: Pneumatic) -> float | None:
    return p.profunditat_mm.minima() if p.profunditat_mm else None


def _desgast_desigual(prof: Profunditat | None) -> bool:
    if not prof or prof.interior is None or prof.exterior is None:
        return False
    return abs(prof.interior - prof.exterior) >= DIFERENCIA_ALINEACIO_MM


def _pressio(prof: Profunditat | None) -> Literal["alta", "baixa"] | None:
    if not prof or None in (prof.interior, prof.centre, prof.exterior):
        return None
    costats = (prof.interior, prof.exterior)
    if prof.centre <= min(costats) - DIFERENCIA_PRESSIO_MM:
        return "alta"
    if prof.centre >= max(costats) + DIFERENCIA_PRESSIO_MM:
        return "baixa"
    return None


def _informe_pneumatic(p: Pneumatic) -> InformePneumatic:
    avisos: list[str] = []
    if _desgast_desigual(p.profunditat_mm):
        avisos.append("Desgast desigual entre l'interior i l'exterior.")
    match _pressio(p.profunditat_mm):
        case "alta":
            avisos.append("El centre està més gastat que els costats: pressió massa alta.")
        case "baixa":
            avisos.append("Els costats estan més gastats que el centre: pressió massa baixa.")
    if p.flanc and p.flanc.dot and p.flanc.dot.edat_anys >= EDAT_AVIS_ANYS:
        avisos.append(f"Fabricat fa {p.flanc.dot.edat_anys} anys: revisar l'estat de la goma.")
    minima = _minima(p)
    return InformePneumatic(
        profunditat_minima_mm=minima, estat=estat_profunditat(minima), avisos=avisos
    )


def _recomanacions_eix(nom: str, eix: list[Pneumatic]) -> list[str]:
    if not eix:
        return []
    recomanacions = []
    pitjor = max((estat_profunditat(_minima(p)) for p in eix), key=_GRAVETAT.__getitem__)
    if pitjor == "illegal":
        recomanacions.append(
            f"Eix {nom}: canviar els dos pneumàtics ara. Estan per sota del mínim legal (1,6 mm)."
        )
    elif pitjor == "canviar":
        recomanacions.append(f"Eix {nom}: canviar els dos pneumàtics.")
    elif pitjor == "planificar":
        recomanacions.append(f"Eix {nom}: planificar el canvi dels pneumàtics aviat.")

    if any(_desgast_desigual(p.profunditat_mm) for p in eix):
        recomanacions.append(f"Eix {nom}: revisar l'alineació.")

    mides = {
        (p.flanc.mida.amplada, p.flanc.mida.perfil, p.flanc.mida.llanta)
        for p in eix
        if p.flanc and p.flanc.mida
    }
    if len(mides) > 1:
        recomanacions.append(f"Eix {nom}: els dos pneumàtics tenen mides diferents.")
    return recomanacions
