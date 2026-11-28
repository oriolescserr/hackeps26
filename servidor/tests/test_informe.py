"""Nivell 4."""

from conftest import llegeix_contracte

from rodi.informe import estat_profunditat, genera_informe
from rodi.model import Vehicle

ID = "6f1c2a9e-3b4d-4c8e-9a1f-2d3e4f5a6b7c"


def vehicle(**profunditats: tuple[float, float, float]) -> Vehicle:
    pneumatics = {
        pos: {"profunditat_mm": {"interior": i, "centre": c, "exterior": e}}
        for pos, (i, c, e) in profunditats.items()
    }
    return Vehicle.model_validate({"id": ID, "matricula": "1234KLM", "pneumatics": pneumatics})


def test_semafor_de_rodi():
    assert estat_profunditat(1.2) == "illegal"
    assert estat_profunditat(1.6) == "canviar"
    assert estat_profunditat(2.2) == "canviar"
    assert estat_profunditat(3.0) == "planificar"
    assert estat_profunditat(4.0) == "correcte"
    assert estat_profunditat(None) == "sense_dades"


def test_es_mira_la_zona_mes_gastada():
    informe = genera_informe(vehicle(DE=(5.0, 5.0, 1.4)))
    assert informe.pneumatics["DE"].profunditat_minima_mm == 1.4
    assert informe.pneumatics["DE"].estat == "illegal"


def test_exemple_de_rodi_canviar_eix_posterior():
    informe = genera_informe(
        vehicle(DE=(4.8, 4.8, 4.8), DD=(4.5, 4.5, 4.5), PE=(2.7, 2.7, 2.7), PD=(2.9, 2.9, 2.9))
    )
    assert informe.estat_general == "canviar"
    assert informe.recomanacions == ["Eix posterior: canviar els dos pneumàtics."]


def test_desgast_desigual_demana_alineacio():
    informe = genera_informe(vehicle(DE=(3.5, 5.0, 5.2)))
    assert "Eix davanter: revisar l'alineació." in informe.recomanacions


def test_centre_gastat_vol_dir_pressio_alta():
    informe = genera_informe(vehicle(DE=(6.0, 4.5, 6.0)))
    assert any("pressió massa alta" in a for a in informe.pneumatics["DE"].avisos)
    assert "Revisar la pressió dels pneumàtics." in informe.recomanacions


def test_tot_correcte():
    informe = genera_informe(vehicle(DE=(6, 6, 6), DD=(6, 6, 6), PE=(6, 6, 6), PD=(6, 6, 6)))
    assert informe.recomanacions == ["Tots els pneumàtics estan en bon estat."]
    assert informe.falten == []


def test_diu_quines_rodes_falten():
    assert genera_informe(vehicle(DE=(6, 6, 6))).falten == ["DD", "PE", "PD"]


def test_informe_del_vehicle_exemple():
    informe = genera_informe(Vehicle.model_validate(llegeix_contracte("vehicle.exemple.json")))
    assert informe.pneumatics["PE"].estat == "canviar"
    assert "Eix posterior: canviar els dos pneumàtics." in informe.recomanacions
