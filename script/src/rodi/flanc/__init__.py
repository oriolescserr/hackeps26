"""Nivells 1 i 2: llegir el flanc del pneumàtic.

- regles.py: text → camps (sense dependències; també existeix en Dart a l'app).
- ocr.py: foto → text amb Tesseract. S'importa a part perquè carrega OpenCV.
"""

from .regles import PUNTUACIO_MAXIMA, llegeix_text, puntuacio

__all__ = ["PUNTUACIO_MAXIMA", "llegeix_text", "puntuacio"]
