"""Nivell 1. Els casos són els mateixos que passa l'app (contracte/casos_flanc.json)."""

from datetime import date

import pytest
from conftest import llegeix_contracte

from rodi.flanc import PUNTUACIO_MAXIMA, llegeix_text, puntuacio

CASOS = llegeix_contracte("casos_flanc.json")
AVUI = date.fromisoformat(CASOS["avui"])


@pytest.mark.parametrize("cas", CASOS["casos"], ids=lambda cas: cas["nom"])
def test_cas_compartit(cas):
    resultat = llegeix_text(cas["text"], avui=AVUI).model_dump(mode="json", exclude={"avisos"})
    assert resultat == cas["esperat"]


def test_avisa_del_que_no_troba():
    dades = llegeix_text("", avui=AVUI)
    assert any("mida" in a for a in dades.avisos)
    assert any("DOT" in a for a in dades.avisos)


def test_puntuacio():
    complet = llegeix_text("MICHELIN 205/55 R16 91V DOT 3423", avui=AVUI)
    assert puntuacio(complet) == PUNTUACIO_MAXIMA
    assert puntuacio(llegeix_text("", avui=AVUI)) == 0
