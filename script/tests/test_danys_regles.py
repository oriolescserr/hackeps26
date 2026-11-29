"""Les regles de la volta de 360°, amb els mateixos casos que l'app."""

import numpy as np
import pytest
from conftest import llegeix_contracte

from rodi.danys import regles as r
from rodi.danys.moviment import mou_peca

CASOS = llegeix_contracte("casos_danys.json")


def det(d):
    return r.Deteccio(d[0], d[1], r.Caixa(*d[2]))


def peces(llista):
    return [r.Peca(nom, 0.9, r.Caixa(x - 10, 0, 20, 20), punts) for nom, x, punts in llista]


@pytest.mark.parametrize("cas", CASOS["neteja"], ids=lambda c: c["nom"])
def test_neteja(cas):
    assert r.neteja(map(det, cas["entra"])) == [det(d) for d in cas["surt"]]


@pytest.mark.parametrize("cas", CASOS["rastres"], ids=lambda c: c["nom"])
def test_rastres(cas):
    mou = tuple(cas["moviment"]) if cas["moviment"] else None
    fotogrames = [[det(d) for d in f] for f in cas["fotogrames"]]
    rastres = r.segueix(fotogrames, cas["ample"], lambda *_: mou)
    persistents = [x for x in rastres if r.persisteix(x)]
    assert len(persistents) == cas["persistents"]
    assert sum(not r.es_reflex(x, cas["ample"]) for x in persistents) == cas["fixos"]


@pytest.mark.parametrize("cas", CASOS["costat"])
def test_costat(cas):
    assert r.costat(peces(cas["peces"]), cas["x"]) == cas["costat"]


@pytest.mark.parametrize("cas", CASOS["zona"])
def test_zona(cas):
    peca = r.peca_del_dany(peces(cas["peces"]))
    if cas["zona"] is None:
        assert peca is None
    else:
        assert r.nom_zona(peca.nom, cas["costat"]) == cas["zona"]
        assert r.nom_tipus(cas["classe"], peca.nom) == cas["tipus"]


@pytest.mark.parametrize("cas", CASOS["possible"])
def test_possible(cas):
    caixa = r.Caixa(0, 0, cas["ample"] * 100, 10)
    assert r.es_possible(cas["classe"], cas["peca"], caixa, 100) is cas["possible"]


@pytest.mark.parametrize("cas", CASOS["fusio"], ids=lambda c: c["nom"])
def test_fusio(cas):
    entra = [r.Troballa(*t) for t in cas["entra"]]
    assert r.fusiona(entra) == [entra[i] for i in cas["surt"]]


@pytest.mark.parametrize("cas", CASOS["finestra"])
def test_finestra(cas):
    assert r.finestra(r.Caixa(*cas["caixa"]), *cas["mida"]) == tuple(cas["finestra"])


def gris(cas, salt):
    """Un fotograma petit en grisos; `salt` és quant s'ha mogut la textura."""
    if not cas["textura"]:
        return np.full((240, 160), 90, np.uint8)
    y, x = np.mgrid[0:240, 0:160].astype(np.int64)
    n = ((x - salt[0]) * 374761393 + (y - salt[1]) * 668265263) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFF).astype(np.uint8)


@pytest.mark.parametrize("cas", CASOS["moviment"], ids=lambda c: c["nom"])
def test_moviment(cas):
    a, b = gris(cas, (0, 0)), gris(cas, cas["salt"])
    surt = mou_peca(a, b, r.Caixa(*cas["caixa"]), cas["escala"])
    assert surt == (tuple(cas["surt"]) if cas["surt"] else None)
