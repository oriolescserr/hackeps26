"""Línia d'ordres: `rodi corregeix`. Proveu `rodi --help`."""

from __future__ import annotations

import argparse
from pathlib import Path

from .correccio import corregeix
from .correccio.analitzadors import ANALITZADORS


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(prog="rodi", description="Rodi Vision")
    ordres = parser.add_subparsers(dest="ordre", required=True)

    correccio = ordres.add_parser(
        "corregeix", help="analitza elements i escriu un JSON per element (script dels jutges)"
    )
    correccio.add_argument("tipus", choices=sorted(ANALITZADORS))
    correccio.add_argument(
        "elements", nargs="+", help="fitxers o carpetes; amb 'text', també el text mateix"
    )
    correccio.add_argument("--sortida", type=Path, help="carpeta on desar un .json per element")

    args = parser.parse_args(argv)
    for linia in corregeix(args.tipus, args.elements, args.sortida):
        print(linia, flush=True)
    return 0
