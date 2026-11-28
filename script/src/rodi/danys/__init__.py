"""Nivell 5: danys de la volta de 360°.

`detecta_danys` és el punt d'entrada: fotogrames → model ONNX → seguiment → zona → `Dany`.
El model és el mateix fitxer que fa servir l'app, i tot es fa en local.
"""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path

from ..model import Dany


@dataclass(frozen=True)
class Recompte:
    """Què ha passat amb els rastres, per a les proves."""

    rastres: int
    sense_persistencia: int
    reflexos: int
    sense_zona: int


def detecta_danys(video: Path) -> list[Dany]:
    return analitza(video)[0]


def analitza(video: Path) -> tuple[list[Dany], Recompte]:
    # OpenCV i ONNX Runtime només es carreguen si cal.
    import cv2

    from ..config import DIR_RESULTATS
    from . import regles as r
    from .detector import DetectorDanys, LectorPeces
    from .moviment import AMPLE, mou_peca
    from .video import Video

    font = Video(video)
    detector = DetectorDanys()
    deteccions: list[list[r.Deteccio]] = []
    grisos = []
    ample = alt = 0
    for _, imatge in font.fotogrames():
        alt, ample = imatge.shape[:2]
        troballes = []
        for x, y, w, h in r.passades(ample, alt):
            for d in detector.detecta(imatge[y : y + h, x : x + w]):
                troballes.append(r.Deteccio(d.classe, d.confianca, d.caixa.mou((x, y))))
        deteccions.append(r.neteja(troballes))
        gris = cv2.cvtColor(imatge, cv2.COLOR_BGR2GRAY)
        mida = (AMPLE, round(alt * AMPLE / ample))
        grisos.append(cv2.resize(gris, mida, interpolation=cv2.INTER_AREA))
    if not grisos:
        raise ValueError(f"El vídeo {video} no té cap fotograma")

    escala = ample / AMPLE
    rastres = r.segueix(
        deteccions, ample, lambda i, j, caixa: mou_peca(grisos[i], grisos[j], caixa, escala)
    )
    persistents = [x for x in rastres if r.persisteix(x)]
    fixos = [x for x in persistents if not r.es_reflex(x, ample)]
    candidats = [(x, r.tria_vista(x, ample)) for x in fixos]

    # Les peces només es miren on cal: al fotograma triat i als del voltant.
    salt = int(r.L["salt_costat_s"] * r.L["fotogrames_per_segon"])
    calen = {
        i
        for _, v in candidats
        for i in range(v.fotograma - salt, v.fotograma + salt + 1)
        if 0 <= i < len(grisos)
    }
    peces = LectorPeces()
    imatges = {i: im for i, im in font.fotogrames(calen)} if candidats else {}
    cache: dict[int, list[r.Peca]] = {}

    def peces_a(i: int) -> list[r.Peca]:
        if i not in cache and i in imatges:
            cache[i] = peces.llegeix(imatges[i], r.Caixa(0, 0, 1, 1))
        return cache.get(i, [])

    trobats: list[tuple[r.Troballa, r.Vista]] = []
    for rastre, v in candidats:
        aqui = peces.llegeix(imatges[v.fotograma], v.deteccio.caixa)
        peca = r.peca_del_dany(aqui)
        caixa = v.deteccio.caixa
        if peca is None or not r.es_possible(rastre.classe, peca.nom, caixa, ample):
            continue
        x = caixa.centre[0]
        costat = r.costat(aqui, x)
        for d in range(1, salt + 1):
            for i in (v.fotograma - d, v.fotograma + d):
                costat = costat or r.costat(peces_a(i), x)
        trobats.append(
            (
                r.Troballa(
                    r.nom_zona(peca.nom, costat),
                    r.nom_tipus(rastre.classe, peca.nom),
                    rastre.confianca,
                    font.segons(v.fotograma),
                    font.segons(rastre.vistes[0].fotograma),
                    font.segons(rastre.vistes[-1].fotograma),
                ),
                v,
            )
        )

    carpeta = DIR_RESULTATS / "danys" / video.stem
    carpeta.mkdir(parents=True, exist_ok=True)
    for vell in carpeta.glob("dany_*.jpg"):
        vell.unlink()
    danys = []
    for n, t in enumerate(r.fusiona([t for t, _ in trobats]), start=1):
        v = next(v for x, v in trobats if x is t)
        cami = carpeta / f"dany_{n:02d}_t{t.segons:05.1f}.jpg"
        cv2.imwrite(str(cami), marca(imatges[v.fotograma], v.deteccio.caixa))
        danys.append(
            Dany(
                zona=t.zona,
                tipus=t.tipus,
                origen="detector",
                confianca=round(t.confianca, 3),
                foto=str(cami),
            )
        )
    recompte = Recompte(
        len(rastres),
        len(rastres) - len(persistents),
        len(persistents) - len(fixos),
        len(candidats) - len(trobats),
    )
    return danys, recompte


def marca(imatge, caixa):
    """El tros 4:3 del fotograma on es veu el dany, amb una anella groga de Rodi."""
    import cv2

    from .regles import finestra

    h, w = imatge.shape[:2]
    _, y, ww, hh = finestra(caixa, w, h)
    tros = imatge[y : y + hh, 0:ww].copy()
    cx, cy = caixa.centre
    eixos = (round(caixa.w * 0.5) + w // 40, round(caixa.h * 0.5) + w // 40)
    gruix = max(2, w // 160)
    centre = (round(cx), round(cy) - y)
    cv2.ellipse(tros, centre, eixos, 0, 0, 360, (58, 55, 54), gruix + 2, cv2.LINE_AA)
    cv2.ellipse(tros, centre, eixos, 0, 0, 360, (0, 208, 246), gruix, cv2.LINE_AA)
    return tros
