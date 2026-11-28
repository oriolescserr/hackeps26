"""Servidor del taller: API per als mòbils i pàgina web per a l'oficina."""

from __future__ import annotations

from pathlib import Path

from fastapi import FastAPI
from fastapi.staticfiles import StaticFiles

from .. import __version__
from ..config import Configuracio
from ..dades import RepositoriVehicles
from .rutes import router

DIR_WEB = Path(__file__).resolve().parent.parent / "web"


def crea_app(config: Configuracio | None = None) -> FastAPI:
    config = config or Configuracio.des_de_entorn()
    app = FastAPI(title="Rodi Vision", version=__version__)
    app.state.repositori = RepositoriVehicles(config.cami_db)
    app.include_router(router, prefix="/api")

    @app.get("/salut")
    def salut() -> dict[str, str]:
        return {"estat": "ok", "versio": __version__}

    # Va l'últim: tot el que no és /api ni /salut és la pàgina del taller.
    app.mount("/", StaticFiles(directory=DIR_WEB, html=True), name="web")
    return app
