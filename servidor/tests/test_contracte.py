"""El model del servidor llegeix i torna a escriure exactament l'exemple del contracte."""

from conftest import llegeix_contracte

from rodi.contracte import taules
from rodi.model import Vehicle


def test_vehicle_exemple_fa_anada_i_tornada():
    exemple = llegeix_contracte("vehicle.exemple.json")
    assert Vehicle.model_validate(exemple).model_dump(mode="json") == exemple


def test_la_matricula_es_normalitza():
    exemple = llegeix_contracte("vehicle.exemple.json")
    vehicle = Vehicle.model_validate({**exemple, "matricula": "1234-klm "})
    assert vehicle.matricula == "1234KLM"


def test_taules_coherents():
    t = taules()
    assert t.index_carrega_kg[91] == 615  # exemple de la presentació de Rodi
    assert t.index_velocitat_kmh["V"] == 240
    llindars = t.llindars_profunditat_mm
    assert llindars["illegal"] < llindars["canviar"] < llindars["planificar"]
