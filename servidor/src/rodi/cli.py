"""Línia d'ordres: `rodi serveix` i `rodi corregeix`. Proveu `rodi --help`."""

from __future__ import annotations

import argparse
import socket
import sys
from pathlib import Path

from .correccio import corregeix
from .correccio.analitzadors import ANALITZADORS


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(prog="rodi", description="Rodi Vision")
    ordres = parser.add_subparsers(dest="ordre", required=True)

    serveix = ordres.add_parser("serveix", help="arrenca el servidor del taller")
    serveix.add_argument("--host", help="per defecte 0.0.0.0 (tota la xarxa)")
    serveix.add_argument("--port", type=int, help="per defecte 8000")

    correccio = ordres.add_parser(
        "corregeix", help="analitza elements i escriu un JSON per element (script dels jutges)"
    )
    correccio.add_argument("tipus", choices=sorted(ANALITZADORS))
    correccio.add_argument(
        "elements", nargs="+", help="fitxers o carpetes; amb 'text', també el text mateix"
    )
    correccio.add_argument("--sortida", type=Path, help="carpeta on desar un .json per element")

    args = parser.parse_args(argv)
    if args.ordre == "serveix":
        return _serveix(args.host, args.port)
    for linia in corregeix(args.tipus, args.elements, args.sortida):
        print(linia, flush=True)
    return 0


def _serveix(host: str | None, port: int | None) -> int:
    import uvicorn

    from .api import crea_app
    from .config import Configuracio

    config = Configuracio.des_de_entorn()
    host, port = host or config.host, port or config.port
    print("Rodi Vision · servidor del taller", file=sys.stderr)
    print(f"  En aquest ordinador: http://localhost:{port}", file=sys.stderr)
    if ip := _ip_local():
        print(f"  Als mòbils (mateixa wifi): http://{ip}:{port}", file=sys.stderr)
    print(f"  Base de dades: {config.cami_db}", file=sys.stderr)
    uvicorn.run(crea_app(config), host=host, port=port)
    return 0


def _ip_local() -> str | None:
    """La IP d'aquest ordinador a la xarxa local. No envia res: només consulta la ruta."""
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            s.connect(("10.255.255.255", 1))
            return s.getsockname()[0]
    except OSError:
        return None
