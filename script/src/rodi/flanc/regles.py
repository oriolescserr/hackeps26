"""Nivell 1: del text del flanc a les dades del pneumàtic.

Funció pura, sense dependències externes. L'app en té una còpia en Dart
(app/lib/flanc/regles.dart). Les dues passen els casos de contracte/casos_flanc.json:
si en canvieu una, canvieu l'altra i afegiu-hi el cas.
"""

from __future__ import annotations

import re
from datetime import date, timedelta

from ..contracte import taules
from ..model import Carrega, DadesFlanc, Dot, Mida, Velocitat

PUNTUACIO_MAXIMA = 5
"""Camps que pot omplir una lectura: mida, càrrega, velocitat, DOT i marca."""

# Lletres que l'OCR confon amb xifres. Només es corregeixen on s'espera una xifra.
_CONFUSIONS = str.maketrans("OQDILSZBG", "000115286")
_X = "[0-9OQDILSZBG]"  # una xifra, o una lletra que l'OCR hi confon

# 205/55 R16 91V, 225/45ZR17 94W, 215/65 R16C 109/107T...
_MIDA = re.compile(
    rf"(?P<amplada>{_X}{{3}})\s*/\s*(?P<perfil>{_X}{{2}})\s*(?P<construccio>Z?R)\s*"
    rf"(?P<llanta>{_X}{{2}})(?:\s*C)?"
    rf"(?:\s*(?P<carrega>{_X}{{2,3}})(?:/{_X}{{2,3}})?\s*(?P<velocitat>[JKLMNPQRSTUHVWY])\b)?"
)
_DOT = re.compile(r"\bD[O0]T\b")
_PECES_DESPRES_DEL_DOT = 5  # DOT + fàbrica + mida + opcional + data
_QUATRE_XIFRES = re.compile(r"\d{4}")


def llegeix_text(text: str, avui: date | None = None) -> DadesFlanc:
    """Interpreta el text d'un flanc. Mai falla: el que no troba queda a None i a `avisos`."""
    avui = avui or date.today()
    t = " ".join(text.upper().split())
    avisos: list[str] = []
    mida, carrega, velocitat = _mida_i_servei(t, avisos)
    dot = _dot(t, avui)
    if dot is None:
        avisos.append("No s'ha trobat la data de fabricació (DOT).")
    return DadesFlanc(
        marca=_marca(t),
        mida=mida,
        carrega=carrega,
        velocitat=velocitat,
        dot=dot,
        extres=_extres(t),
        avisos=avisos,
    )


def puntuacio(dades: DadesFlanc) -> int:
    """Quants camps s'han trobat. Serveix per triar la millor de diverses lectures."""
    camps = (dades.mida, dades.carrega, dades.velocitat, dades.dot, dades.marca)
    return sum(camp is not None for camp in camps)


def _xifres(text: str) -> int:
    return int(text.translate(_CONFUSIONS))


def _mida_valida(amplada: int, perfil: int, llanta: int) -> bool:
    return (
        125 <= amplada <= 355
        and amplada % 5 == 0
        and 25 <= perfil <= 85
        and perfil % 5 == 0
        and 10 <= llanta <= 24
    )


def _mida_i_servei(
    t: str, avisos: list[str]
) -> tuple[Mida | None, Carrega | None, Velocitat | None]:
    millor = None
    for m in _MIDA.finditer(t):
        amplada, perfil, llanta = (_xifres(m[g]) for g in ("amplada", "perfil", "llanta"))
        mida = (
            Mida(amplada=amplada, perfil=perfil, construccio=m["construccio"], llanta=llanta)
            if _mida_valida(amplada, perfil, llanta)
            else None
        )
        carrega = None
        if m["carrega"]:
            index = _xifres(m["carrega"])
            kg = taules().index_carrega_kg.get(index)
            carrega = Carrega(index=index, kg=kg) if kg else None
        velocitat = None
        if m["velocitat"]:
            kmh = taules().index_velocitat_kmh.get(m["velocitat"])
            velocitat = Velocitat(codi=m["velocitat"], kmh=kmh) if kmh else None
        punts = 3 * (mida is not None) + (carrega is not None) + (velocitat is not None)
        if millor is None or punts > millor[0]:
            millor = (punts, mida, carrega, velocitat, m)

    if millor is None:
        avisos.append("No s'ha trobat la mida (com 205/55 R16).")
        return None, None, None
    _, mida, carrega, velocitat, m = millor
    if mida is None:
        llegida = f"{m['amplada']}/{m['perfil']} {m['construccio']}{m['llanta']}"
        avisos.append(f"La mida llegida ({llegida}) no és vàlida.")
    return mida, carrega, velocitat


def _dot(t: str, avui: date) -> Dot | None:
    """Data de fabricació: les quatre últimes xifres del DOT (setmana i any, 3423)."""
    m = _DOT.search(t)
    if m:
        peces = t[m.end() :].split()[:_PECES_DESPRES_DEL_DOT]
        candidats = [re.sub(r"[^0-9A-Z]", "", p).translate(_CONFUSIONS) for p in peces]
    else:
        # Sense la paraula DOT, acceptem un grup solt de quatre xifres.
        candidats = [p for p in t.split() if _QUATRE_XIFRES.fullmatch(p)]
    for candidat in reversed(candidats):
        if _QUATRE_XIFRES.fullmatch(candidat):
            dot = _data(int(candidat[:2]), int(candidat[2:]), avui)
            if dot:
                return dot
    return None


def _data(setmana: int, any_curt: int, avui: date) -> Dot | None:
    if not 1 <= setmana <= 53:
        return None
    any_ = 2000 + any_curt
    if any_ > avui.year:
        return None
    dies = (avui - (date(any_, 1, 1) + timedelta(days=7 * (setmana - 1)))).days
    if dies < 0:
        return None
    return Dot(setmana=setmana, any=any_, edat_anys=int(dies / 365.25))


def _posicio(t: str, patro: str) -> int | None:
    m = re.search(rf"(?<![A-Z0-9]){re.escape(patro)}(?![A-Z0-9])", t)
    return m.start() if m else None


def _marca(t: str) -> str | None:
    """La marca que surt primer al text; si no n'hi ha cap, la d'un model conegut."""
    for noms in (
        {marca: marca for marca in taules().marques},
        taules().models,
    ):
        trobades = [
            (pos, marca) for nom, marca in noms.items() if (pos := _busca_nom(t, nom)) is not None
        ]
        if trobades:
            return min(trobades, key=lambda x: x[0])[1]
    return None


_PARAULA = re.compile(r"[A-Z0-9]+")


def _busca_nom(t: str, nom: str) -> int | None:
    """Posició d'una marca o model. Tolera errors d'OCR en noms d'una paraula llarga:
    una lletra de diferència a partir de 5 lletres, dues a partir de 8."""
    nom = nom.upper()
    pos = _posicio(t, nom)
    if pos is not None or not _PARAULA.fullmatch(nom) or len(nom) < 5:
        return pos
    maxim = 2 if len(nom) >= 8 else 1
    for m in _PARAULA.finditer(t):
        paraula = m.group()
        if abs(len(paraula) - len(nom)) <= maxim and _distancia(paraula, nom) <= maxim:
            return m.start()
    return None


def _distancia(a: str, b: str) -> int:
    """Distància de Levenshtein: lletres a afegir, treure o canviar."""
    fila = list(range(len(b) + 1))
    for i, ca in enumerate(a, start=1):
        anterior, fila[0] = fila[0], i
        for j, cb in enumerate(b, start=1):
            anterior, fila[j] = fila[j], min(fila[j] + 1, fila[j - 1] + 1, anterior + (ca != cb))
    return fila[-1]


def _extres(t: str) -> list[str]:
    return [
        nom
        for nom, patrons in taules().extres.items()
        if any(_posicio(t, patro) is not None for patro in patrons)
    ]
