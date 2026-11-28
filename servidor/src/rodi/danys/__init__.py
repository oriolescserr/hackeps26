"""Nivell 5: danys de la volta de 360°.

`detecta_danys` és el punt d'entrada. Quan hi hagi un detector (fotogrames del vídeo
→ model → zona del cotxe), entra aquí i la resta del programa no canvia: l'API, el
script de correcció i l'informe ja treballen amb una llista de `Dany`.
"""

from __future__ import annotations

from pathlib import Path

from ..model import Dany


def detecta_danys(video: Path) -> list[Dany]:
    """De moment no detecta res. Els danys es poden afegir a mà des del mòbil."""
    return []
