"""On és el contracte. Es pot canviar amb la variable d'entorn RODI_CONTRACTE."""

from __future__ import annotations

import os
from pathlib import Path

ARREL = Path(__file__).resolve().parents[3]
"""Arrel del repositori (script/src/rodi/config.py → tres carpetes amunt)."""

DIR_CONTRACTE = Path(os.environ.get("RODI_CONTRACTE", ARREL / "contracte"))

DIR_MODELS = ARREL / "app" / "assets" / "models"
"""Els models són els mateixos fitxers que porta l'app (`make models`)."""

DIR_RESULTATS = Path(os.environ.get("RODI_RESULTATS", ARREL / "resultats"))
