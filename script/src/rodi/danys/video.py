"""Els fotogrames del vídeo, a instants fixos i ja drets."""

from __future__ import annotations

from collections.abc import Iterator
from pathlib import Path

import cv2
import numpy as np

from .regles import L


class Video:
    def __init__(self, cami: Path) -> None:
        self._c = cv2.VideoCapture(str(cami))
        if not self._c.isOpened():
            raise ValueError(f"No es pot obrir el vídeo {cami}")
        self._pas = 1 / L["fotogrames_per_segon"]

    def fotogrames(self, nomes: set[int] | None = None) -> Iterator[tuple[int, np.ndarray]]:
        """Llegeix seguit, sense saltar: així els instants són exactes."""
        self._c.set(cv2.CAP_PROP_POS_FRAMES, 0)
        i = 0
        while self._c.grab():
            t = self._c.get(cv2.CAP_PROP_POS_MSEC) / 1000
            if t + 1e-3 < i * self._pas:
                continue
            if nomes is None or i in nomes:
                ok, imatge = self._c.retrieve()
                if ok:
                    yield i, imatge
            i += 1

    def segons(self, i: int) -> float:
        return i * self._pas
