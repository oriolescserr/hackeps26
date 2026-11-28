"""Els cinc vídeos de Rodi, amb el model de l'app. Es salten si no hi ha vídeos o models.

Cal demanar-los, perquè triguen minuts: RODI_VIDEOS=1 uv run pytest tests/test_danys_videos.py
"""

import json
import os
from pathlib import Path

import pytest

from rodi.cli import main
from rodi.config import ARREL, DIR_MODELS
from rodi.danys.avaluacio import avalua

DADES = ARREL / "dades" / "hackeps-2026-videos-360"
ESPERAT = DADES / "esperat.json"


def test_avaluacio():
    fila = {"nom": "1", "zona": "Capó", "tipus": ["Cop"], "segons": [5, 6]}
    esperat = {"max_falsos": 0, "obligatories": [fila], "neutres": [], "prohibides": []}
    bo = {"zona": "Capó", "tipus": "Cop", "foto": "/x/dany_01_t006.5.jpg"}
    tard = {**bo, "foto": "/x/dany_02_t009.0.jpg"}
    assert avalua([bo], esperat).passa
    assert not avalua([], esperat).passa
    assert avalua([bo, tard], esperat).sense_fila == ["Cop · Capó · 9.0 s"]


def test_un_video_que_no_existeix_es_un_error(tmp_path, capsys):
    main(["corregeix", "danys", str(tmp_path / "volta.mp4")])
    [linia] = capsys.readouterr().out.splitlines()
    assert "No es pot obrir el vídeo" in json.loads(linia)["error"]


@pytest.mark.skipif(
    not (os.environ.get("RODI_VIDEOS") and ESPERAT.exists() and any(DIR_MODELS.glob("*.onnx"))),
    reason="calen RODI_VIDEOS=1, els vídeos i els models",
)
@pytest.mark.parametrize("nom", ["angel", "bea", "elisenda", "jordi", "sergi"])
def test_video(nom, capsys):
    assert main(["corregeix", "danys", str(DADES / "videos-360" / f"{nom}.mp4")]) == 0
    danys = json.loads(capsys.readouterr().out)["resultat"]["danys"]
    for d in danys:
        assert d["origen"] == "detector" and d["zona"] and d["tipus"]
        assert Path(d["foto"]).stat().st_size > 0
    a = avalua(danys, json.loads(ESPERAT.read_text(encoding="utf-8"))[nom])
    assert a.passa, a
