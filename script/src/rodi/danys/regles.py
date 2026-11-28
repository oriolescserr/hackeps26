"""Regles de la volta de 360°: de les deteccions de cada fotograma als danys.

Bessones de app/lib/danys/regles.dart. Funcions pures: els píxels i els models queden fora.
"""

from __future__ import annotations

import math
from collections.abc import Callable, Iterable
from dataclasses import dataclass, field

from ..contracte import taules

_T = taules().danys
L: dict[str, float] = _T["llindars"]

Punt = tuple[float, float]


@dataclass(frozen=True)
class Caixa:
    """Rectangle en píxels del fotograma: cantonada de dalt a l'esquerra i mida."""

    x: float
    y: float
    w: float
    h: float

    @property
    def centre(self) -> Punt:
        return self.x + self.w / 2, self.y + self.h / 2

    def iou(self, b: Caixa) -> float:
        iw = min(self.x + self.w, b.x + b.w) - max(self.x, b.x)
        ih = min(self.y + self.h, b.y + b.h) - max(self.y, b.y)
        if iw <= 0 or ih <= 0:
            return 0.0
        return iw * ih / (self.w * self.h + b.w * b.h - iw * ih)

    def mou(self, d: Punt) -> Caixa:
        return Caixa(self.x + d[0], self.y + d[1], self.w, self.h)


@dataclass(frozen=True)
class Deteccio:
    classe: str
    confianca: float
    caixa: Caixa


@dataclass(frozen=True)
class Vista:
    """Una detecció en un fotograma. `moviment` és el de la peça des de la vista anterior."""

    fotograma: int
    deteccio: Deteccio
    moviment: Punt | None = None


@dataclass
class Rastre:
    classe: str
    vistes: list[Vista] = field(default_factory=list)

    @property
    def confianca(self) -> float:
        return max(v.deteccio.confianca for v in self.vistes)


@dataclass(frozen=True)
class Peca:
    nom: str
    confianca: float
    caixa: Caixa
    punts: int = 0
    """Quants dels 25 punts de la graella del dany cauen dins de la peça."""


Moviment = Callable[[int, int, Caixa], "Punt | None"]
"""Quant s'ha mogut la peça que envolta la caixa entre dos fotogrames."""


# ---- Deteccions ----


def llindar(classe: str) -> float | None:
    """La confiança mínima de la classe. None si no és un dany de la carrosseria."""
    if classe not in _T["tipus"]:
        return None
    if classe == "broken_lamp":
        return L["confianca_llum"]
    return L["confianca_vidre"] if classe == "shattered_glass" else L["confianca"]


def passades(w: int, h: int) -> list[tuple[int, int, int, int]]:
    """Dos quadrats del costat curt, un a cada punta.

    El fotograma sencer no hi és: a l'A142 no hi cabia de temps.
    """
    c = min(w, h)
    return [(0, 0, c, c), (w - c, h - c, c, c)]


def neteja(deteccions: Iterable[Deteccio]) -> list[Deteccio]:
    """Treu les que es repeteixen entre passades (NMS per classe)."""
    surt: list[Deteccio] = []
    for d in sorted(deteccions, key=lambda d: -d.confianca):
        minim = llindar(d.classe)
        if minim is None or d.confianca < minim:
            continue
        if all(d.classe != s.classe or d.caixa.iou(s.caixa) <= L["iou"] for s in surt):
            surt.append(d)
    return surt


# ---- Seguiment ----


def _a_prop(a: Caixa, b: Caixa, ample: float) -> bool:
    (ax, ay), (bx, by) = a.centre, b.centre
    return a.iou(b) >= 0.1 or math.hypot(ax - bx, ay - by) <= 0.06 * ample


def segueix(fotogrames: list[list[Deteccio]], ample: float, moviment: Moviment) -> list[Rastre]:
    """Uneix les deteccions del mateix dany. Pot faltar en un fotograma entremig."""
    rastres: list[Rastre] = []
    for i, deteccions in enumerate(fotogrames):
        ocupats: set[int] = set()
        previstes: dict[int, Punt | None] = {}
        for d in sorted(deteccions, key=lambda d: -d.confianca):
            millor: tuple[float, int] | None = None
            for k, r in enumerate(rastres):
                ultima = r.vistes[-1]
                if r.classe != d.classe or k in ocupats or i - ultima.fotograma > 2:
                    continue
                caixa = ultima.deteccio.caixa
                if k not in previstes:
                    previstes[k] = moviment(ultima.fotograma, i, caixa)
                mou = previstes[k]
                llocs = [caixa] if mou is None else [caixa.mou(mou), caixa]
                if not any(_a_prop(x, d.caixa, ample) for x in llocs):
                    continue
                dist = min(math.dist(x.centre, d.caixa.centre) for x in llocs)
                if millor is None or dist < millor[0]:
                    millor = (dist, k)
            if millor is None:
                rastres.append(Rastre(d.classe, [Vista(i, d)]))
                ocupats.add(len(rastres) - 1)
            else:
                k = millor[1]
                rastres[k].vistes.append(Vista(i, d, previstes[k]))
                ocupats.add(k)
    return rastres


def persisteix(r: Rastre) -> bool:
    """Un sol fotograma mai no és un dany. Si cap vista és clara, en calen més."""
    forta = r.confianca >= L["confianca_forta"]
    return len(r.vistes) >= (L["fotogrames"] if forta else L["fotogrames_febles"])


def es_reflex(r: Rastre, ample: float) -> bool:
    """Un reflex no es mou amb la peça. Si la peça gairebé no s'ha mogut, no se sap."""
    peca, caixa = [0.0, 0.0], [0.0, 0.0]
    for abans, ara in zip(r.vistes, r.vistes[1:], strict=False):
        if ara.moviment is None:
            continue
        (ax, ay), (bx, by) = abans.deteccio.caixa.centre, ara.deteccio.caixa.centre
        peca = [peca[0] + ara.moviment[0], peca[1] + ara.moviment[1]]
        caixa = [caixa[0] + bx - ax, caixa[1] + by - ay]
    total = math.hypot(*peca)
    if total < L["moviment_minim"] * ample:
        return False
    return math.dist(peca, caixa) / total > L["reflex"]


# ---- On és ----

# On cau cada peça al llarg del cotxe, del morro (0) a la cua (5).
_ALLARG = {
    "front-bumper": 0,
    "grille": 0,
    "headlight": 0,
    "front-wheel": 1,
    "fender": 1,
    "front-door": 2,
    "front-window": 2,
    "back-door": 3,
    "back-window": 3,
    "back-wheel": 4,
    "quarter-panel": 4,
    "tail-light": 5,
    "back-bumper": 5,
}
_FRONTAL = {"front-bumper", "grille", "windshield", "hood"}
_POSTERIOR = {"back-bumper", "trunk", "back-windshield"}


def costat(peces: list[Peca], x: float) -> str | None:
    """Costat del cotxe ("esquerre" o "dret") del punt `x`, amb les peces que es veuen.

    Si el morro queda a l'esquerra de la imatge, es veu el costat esquerre. De cara o de
    cua, la dreta de la imatge és el costat esquerre o el dret.
    """
    llocs = [(a, p.caixa.centre[0]) for p in peces if (a := _ALLARG.get(p.nom)) is not None]
    if len({a for a, _ in llocs}) > 1:
        ma = sum(a for a, _ in llocs) / len(llocs)
        mx = sum(c for _, c in llocs) / len(llocs)
        suma = sum((a - ma) * (c - mx) for a, c in llocs)
        if suma != 0:
            return "esquerre" if suma > 0 else "dret"
    for cares, a_la_dreta, a_l_esquerra in (
        (_FRONTAL, "esquerre", "dret"),
        (_POSTERIOR, "dret", "esquerre"),
    ):
        centres = [p.caixa.centre[0] for p in peces if p.nom in cares]
        if centres:
            return a_la_dreta if x > sum(centres) / len(centres) else a_l_esquerra
    return None


def peca_del_dany(peces: list[Peca]) -> Peca | None:
    """La peça que cobreix més graella, si en cobreix com a mínim la meitat."""
    bones = [p for p in peces if p.punts >= 13]
    return max(bones, key=lambda p: (p.punts, p.confianca)) if bones else None


_VIDRES = {"windshield", "back-windshield", "front-window", "back-window"}
_LLUMS = {"headlight", "tail-light"}
_SENSE_XAPA = _VIDRES | _LLUMS | {"grille", "license-plate"}


def es_possible(classe: str, peca: str, caixa: Caixa, ample: float) -> bool:
    """Cada dany només pot ser on toca: un vidre es trenca, la xapa es ratlla.

    Una caixa gairebé tan ampla com el fotograma no diu on és res, llevat d'un vidre.
    """
    if classe == "shattered_glass":
        return peca in _VIDRES
    if classe == "broken_lamp":
        return peca in _LLUMS
    return peca not in _SENSE_XAPA and caixa.w <= L["amplada_maxima"] * ample


def nom_zona(peca: str, costat: str | None) -> str:
    nom, forma = _T["zones"][peca]
    if not forma or costat is None:
        return nom
    if forma == "costat":
        return f"{nom}, costat {costat}"
    return f"{nom} {costat if forma == 'm' else {'esquerre': 'esquerra', 'dret': 'dreta'}[costat]}"


def nom_tipus(classe: str, peca: str) -> str:
    if peca in ("front-wheel", "back-wheel") and classe in ("dent", "scratch", "crack"):
        return _T["tipus_llanta"]
    return _T["tipus"][classe]


# ---- La llista final ----


@dataclass(frozen=True)
class Troballa:
    zona: str
    tipus: str
    confianca: float
    segons: float
    """Quan s'ha vist al fotograma triat."""
    inici: float
    fi: float


def fusiona(troballes: list[Troballa]) -> list[Troballa]:
    """El mateix dany vist en una altra passada és una sola fila: la més clara."""
    surt: list[Troballa] = []
    for t in sorted(troballes, key=lambda t: (-t.confianca, t.inici)):
        repetida = any(
            s.zona == t.zona
            and s.tipus == t.tipus
            and max(s.inici - t.fi, t.inici - s.fi) > L["salt_fusio_s"]
            for s in surt
        )
        if not repetida:
            surt.append(t)
    return sorted(surt, key=lambda t: (t.inici, t.segons))


def tria_vista(r: Rastre, ample: float) -> Vista:
    """La més clara de les que cauen al 75 % central, perquè la llista la retalla quadrada."""
    centrals = [v for v in r.vistes if 0.125 * ample <= v.deteccio.caixa.centre[0] <= 0.875 * ample]
    return max(centrals or r.vistes, key=lambda v: v.deteccio.confianca)


def finestra(caixa: Caixa, w: int, h: int) -> tuple[int, int, int, int]:
    """El tros 4:3 del fotograma, d'ample sencer, amb el dany al mig de l'alçada."""
    alt = min(h, round(w * 3 / 4))
    y = round(caixa.centre[1] - alt / 2)
    return 0, max(0, min(h - alt, y)), w, alt
