"""Configuració del servidor. Tot es pot canviar amb variables d'entorn."""

from __future__ import annotations

import os
from dataclasses import dataclass
from pathlib import Path

ARREL = Path(__file__).resolve().parents[3]
"""Arrel del repositori (servidor/src/rodi/config.py → tres carpetes amunt)."""

DIR_CONTRACTE = Path(os.environ.get("RODI_CONTRACTE", ARREL / "contracte"))


@dataclass(frozen=True)
class Configuracio:
    cami_db: Path
    host: str = "0.0.0.0"
    port: int = 8000

    @classmethod
    def des_de_entorn(cls) -> Configuracio:
        return cls(
            cami_db=Path(os.environ.get("RODI_DB", ARREL / "dades" / "rodi.sqlite")),
            host=os.environ.get("RODI_HOST", "0.0.0.0"),
            port=int(os.environ.get("RODI_PORT", "8000")),
        )
