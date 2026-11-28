import json
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from rodi.api import crea_app
from rodi.config import DIR_CONTRACTE, Configuracio


def llegeix_contracte(nom: str):
    return json.loads((DIR_CONTRACTE / nom).read_text(encoding="utf-8"))


@pytest.fixture
def client(tmp_path: Path) -> TestClient:
    return TestClient(crea_app(Configuracio(cami_db=tmp_path / "proves.sqlite")))
