"""Nivell 3: la geometria de la moneda, amb monedes sintètiques de fondària coneguda."""

import math
import random

import pytest

from rodi.profunditat.moneda import DIAMETRES_MM, ajusta_cercle, profunditat_des_de_punts


def moneda(diametre_mm, fondaria_mm, px_per_mm=30.0, gir_graus=0.0, soroll_px=0.0):
    """Punts de la vora visible i de la goma, com els marcaria una persona."""
    aleatori = random.Random(7)
    r = diametre_mm / 2 * px_per_mm
    cx, cy = 1000.0, 900.0
    y_goma = cy + r - fondaria_mm * px_per_mm
    a = math.radians(gir_graus)

    def gira(x, y):
        dx, dy = x - cx, y - cy
        return cx + dx * math.cos(a) - dy * math.sin(a), cy + dx * math.sin(a) + dy * math.cos(a)

    limit = math.acos(max(-1.0, -(y_goma - cy) / r))  # tros de vora per sobre de la goma
    vora = []
    for i in range(7):
        t = -limit * 0.95 + i * limit * 1.9 / 6
        x = cx + r * math.sin(t) + aleatori.uniform(-soroll_px, soroll_px)
        y = cy - r * math.cos(t) + aleatori.uniform(-soroll_px, soroll_px)
        vora.append(gira(x, y))
    goma = (gira(cx - 1.4 * r, y_goma), gira(cx + 1.4 * r, y_goma))
    return vora, goma


@pytest.mark.parametrize("diametre", DIAMETRES_MM.values())
@pytest.mark.parametrize("fondaria", [0.0, 1.6, 3.0, 5.0, 8.0])
@pytest.mark.parametrize("gir", [0, 25, -90, 180])
def test_exacte_sense_soroll(diametre, fondaria, gir):
    vora, goma = moneda(diametre, fondaria, gir_graus=gir)
    assert profunditat_des_de_punts(vora, goma, diametre).profunditat_mm == pytest.approx(
        fondaria, abs=1e-6
    )


def test_punts_desviats_dos_pixels_donen_menys_d_una_desena():
    for fondaria in (1.6, 3.0, 5.0, 8.0):
        vora, goma = moneda(23.25, fondaria, soroll_px=2)
        mesura = profunditat_des_de_punts(vora, goma, 23.25)
        assert abs(mesura.profunditat_mm - fondaria) < 0.1


def test_calen_tres_punts():
    with pytest.raises(ValueError):
        ajusta_cercle([(0, 0), (1, 1)])
