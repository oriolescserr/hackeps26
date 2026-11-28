"""El script de correcció: un JSON per element, i mai s'atura per un element dolent."""

import json
import shutil

import pytest

from rodi.cli import main


def sortida(capsys) -> list[dict]:
    return [json.loads(linia) for linia in capsys.readouterr().out.splitlines()]


def test_text_directe(capsys):
    assert main(["corregeix", "text", "205/55 R16 91V 3423"]) == 0
    [element] = sortida(capsys)
    assert element["resultat"]["mida"]["amplada"] == 205
    assert element["resultat"]["carrega"]["kg"] == 615


def test_carpeta_i_fitxers_de_sortida(tmp_path, capsys):
    (tmp_path / "a.txt").write_text("205/55 R16 91V", encoding="utf-8")
    (tmp_path / "b.txt").write_text("225/45 R17 94W", encoding="utf-8")
    (tmp_path / "ignorat.jpg").write_bytes(b"")
    main(["corregeix", "text", str(tmp_path), "--sortida", str(tmp_path / "resultats")])
    assert [e["resultat"]["mida"]["amplada"] for e in sortida(capsys)] == [205, 225]
    assert sorted(p.name for p in (tmp_path / "resultats").iterdir()) == ["a.json", "b.json"]


def test_un_element_dolent_no_atura_la_resta(tmp_path, capsys):
    main(["corregeix", "flanc", str(tmp_path / "no-existeix.jpg")])
    [element] = sortida(capsys)
    assert "error" in element


def test_profunditat_pendent_torna_error_clar(tmp_path, capsys):
    main(["corregeix", "profunditat", str(tmp_path / "roda.jpg")])
    [element] = sortida(capsys)
    assert "NotImplementedError" in element["error"]


def test_danys_torna_llista_buida(tmp_path, capsys):
    main(["corregeix", "danys", str(tmp_path / "volta.mp4")])
    [element] = sortida(capsys)
    assert element["resultat"] == {"danys": []}


@pytest.mark.skipif(shutil.which("tesseract") is None, reason="cal Tesseract instal·lat")
def test_flanc_amb_imatge_sintetica(tmp_path, capsys):
    import cv2
    import numpy as np

    imatge = np.full((260, 1300, 3), 255, np.uint8)
    cv2.putText(imatge, "205/55 R16 91V", (40, 170), cv2.FONT_HERSHEY_SIMPLEX, 3, (0, 0, 0), 6)
    cami = tmp_path / "flanc.png"
    cv2.imwrite(str(cami), imatge)
    main(["corregeix", "flanc", str(cami)])
    [element] = sortida(capsys)
    assert element["resultat"]["mida"] == {
        "amplada": 205,
        "perfil": 55,
        "construccio": "R",
        "llanta": 16,
    }
