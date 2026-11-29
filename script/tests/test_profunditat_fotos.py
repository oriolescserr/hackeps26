"""Nivell 3: la moneda i la goma es troben soles a fotos pintades de fondària coneguda."""

import math

import numpy as np
import pytest

from rodi.profunditat.detecta_cercle import detecta_moneda_clara
from rodi.profunditat.detecta_goma import detecta_goma
from rodi.profunditat.detecta_moneda import detecta_moneda
from rodi.profunditat.ellipse import Ellipse, ajusta_ellipses
from rodi.profunditat.mesura import (
    FotoZona,
    SenseMesura,
    elements_de_carpeta,
    fotos_element,
    mesura_rgb,
    resum,
    zona_i_pneumatic,
)
from rodi.profunditat.moneda import mesura_inclinada, profunditat_des_de_punts

AMPLE, ALT = 900, 1200
GOMA, OR, PLATA, PELL = (70, 70, 72), (150, 125, 70), (130, 130, 132), (200, 145, 130)
RODONA = Ellipse(450, 600, 200, 200, 0)
YS, XS = np.mgrid[0:ALT, 0:AMPLE].astype(float)


def radis(e):
    """Quant lluny del centre és cada píxel, en radis de la moneda (1 és la vora)."""
    c, s = math.cos(e.angle), math.sin(e.angle)
    dx, dy = XS - e.x, YS - e.y
    return np.hypot((dx * c + dy * s) / e.semi_major, (-dx * s + dy * c) / e.semi_menor)


def foto(e=None, ratlles=(), dit=True, mig_gruix=7):
    rgb = np.full((ALT, AMPLE, 3), GOMA, np.uint8)
    for y in ratlles:
        rgb[np.abs(YS - y) <= mig_gruix] = (15, 15, 16)
    if e is not None:
        d = radis(e)
        rgb[d <= 1] = OR
        rgb[d <= 1 / 1.41] = PLATA
        if dit:
            rgb[(e.y - 0.6 * e.semi_major > YS) & (np.abs(XS - e.x) < e.semi_major)] = PELL
    return rgb


@pytest.mark.parametrize(
    "e",
    [
        RODONA,
        Ellipse(400, 700, 220, 155, math.pi / 2),
        Ellipse(500, 500, 240, 170, 1.2),
    ],
)
def test_troba_la_moneda(e):
    trobada = detecta_moneda(foto(e))
    assert math.hypot(trobada.x - e.x, trobada.y - e.y) < 0.03 * e.semi_major
    assert trobada.semi_major == pytest.approx(e.semi_major, rel=0.03)
    assert trobada.proporcio == pytest.approx(e.proporcio, abs=0.04)


def test_sense_moneda_no_proposa_res():
    assert detecta_moneda(foto()) is None
    disc = foto()
    disc[radis(RODONA) <= 1] = OR  # una rodona daurada sense anell no és la moneda
    assert detecta_moneda(disc) is None
    assert detecta_moneda_clara(foto()) is None


def test_la_goma_es_la_ratlla_mes_alta():
    (ax, ay), (bx, by) = detecta_goma(foto(RODONA, [720, 770], dit=False), RODONA)
    assert ay == pytest.approx(720, abs=8)
    assert by == pytest.approx(720, abs=8)
    assert ax < RODONA.x < bx


@pytest.mark.parametrize("ratlles", [[], [520]])
def test_sense_ratlla_bona_no_hi_ha_goma(ratlles):
    assert detecta_goma(foto(RODONA, ratlles, dit=False), RODONA) is None


@pytest.mark.parametrize("y", [700, 720, 740])
def test_de_la_foto_als_mil_limetres(y):
    esperada = (RODONA.y + RODONA.semi_major - y) * 23.25 / (2 * RODONA.semi_major)
    assert mesura_rgb(foto(RODONA, [y])).profunditat_mm == pytest.approx(esperada, abs=0.5)


def test_sense_goma_no_s_inventa_cap_numero():
    with pytest.raises(SenseMesura, match="goma"):
        mesura_rgb(foto(RODONA))
    with pytest.raises(SenseMesura, match="moneda"):
        mesura_rgb(foto())


def test_moneda_clara_sobre_goma_negra():
    rgb = np.full((ALT, AMPLE, 3), 25, np.uint8)
    rgb[(radis(RODONA) <= 1) & (YS < 720)] = 200
    vora, goma = detecta_moneda_clara(rgb)
    mesura = profunditat_des_de_punts(vora, goma, 23.25)
    assert mesura.profunditat_mm == pytest.approx(80 * 23.25 / 400, abs=0.15)
    assert mesura_rgb(rgb).profunditat_mm == mesura.profunditat_mm


def test_inclinada_la_fondaria_es_la_mateixa_que_de_cara():
    e = Ellipse(1000, 900, 300, 195, 0.4)

    def inclina(x, y):
        c, s = math.cos(e.angle), math.sin(e.angle)
        u = (x - e.x) * c + (y - e.y) * s
        v = (-(x - e.x) * s + (y - e.y) * c) * e.proporcio
        return e.x + u * c - v * s, e.y + u * s + v * c

    mesura = mesura_inclinada(e, (inclina(600, 1110), inclina(1400, 1110)), 23.25)
    assert mesura.profunditat_mm == pytest.approx(90 * 23.25 / 600, abs=1e-6)


def test_ajusta_dues_vores_alhora():
    t = np.linspace(0, 2 * math.pi, 40, endpoint=False)
    dins = Ellipse(300, 400, 100, 70, 0.5)
    trobades = ajusta_ellipses([dins.punts(t), dins.eixos(1.4).punts(t)])
    assert [e.semi_major for e in trobades] == pytest.approx([100, 140])
    assert trobades[0].angle % math.pi == pytest.approx(0.5)


@pytest.mark.parametrize(
    ("nom", "zona", "pneumatic"),
    [
        ("interior", "interior", ""),
        ("roda1_interior", "interior", "roda1"),
        ("DE-Central", "centre", "de"),
        ("roda1_exterior_2", "exterior", "roda1"),
        ("IMG-20261128", None, "IMG-20261128"),
    ],
)
def test_la_zona_surt_del_nom(nom, zona, pneumatic):
    assert zona_i_pneumatic(nom) == (zona, pneumatic)


def test_un_element_per_pneumatic(tmp_path):
    for nom in (
        "DE/interior.jpg",
        "DE/centre.jpg",
        "roda1_interior.jpg",
        "roda1_centre.jpg",
        "roda2-centre.jpg",
        "IMG_7.jpg",
    ):
        (tmp_path / nom).parent.mkdir(exist_ok=True)
        (tmp_path / nom).touch()
    noms = {e.removeprefix(f"{tmp_path}/") for e in elements_de_carpeta(tmp_path)}
    assert noms == {"DE", "roda1", "roda2", "IMG_7.jpg"}
    assert len(fotos_element(tmp_path / "DE")) == 2
    assert len(fotos_element(tmp_path / "roda1")) == 2
    assert elements_de_carpeta(tmp_path / "DE") == [str(tmp_path / "DE")]


def test_el_resum_te_la_forma_del_contracte(tmp_path):
    bona = mesura_rgb(foto(RODONA, [720]))
    r = resum(
        [
            FotoZona(tmp_path / "interior.jpg", "interior", bona),
            FotoZona(tmp_path / "centre.jpg", "centre", None, "No s'ha trobat la moneda."),
        ]
    )
    assert r["profunditat_mm"] == {
        "interior": round(bona.profunditat_mm, 2),
        "centre": None,
        "exterior": None,
    }
    assert r["fotos"][1]["avis"] == "No s'ha trobat la moneda."
    with pytest.raises(SenseMesura):
        resum([FotoZona(tmp_path / "x.jpg", None, None, "res")])
