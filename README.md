# Rodi Vision

Revisió d'entrada de vehicles al taller amb el mòbil, per al repte de Rodi Motor Services a la HackEPS 2026. El recepcionista fa la volta al cotxe i en menys de 3 minuts té les dades dels quatre pneumàtics, la profunditat del dibuix i un informe per al client.

Tot funciona a la xarxa local del taller: les fotos no surten de la sala i no hi ha cap servei al núvol.

## Com funciona

```mermaid
flowchart LR
  subgraph Mòbil [Mòbil · Flutter]
    F[Foto del flanc] --> M[ML Kit<br/>imatge → text]
    M --> R1[Regles<br/>text → camps]
    R1 --> E[Camps editables<br/>i profunditats]
  end
  subgraph Ordinador [Ordinador del taller · Python]
    A[API FastAPI] --> B[(SQLite)]
    A --> I[Informe]
    W[Pàgina del taller] --> A
    C[rodi corregeix<br/>script dels jutges] --> T[Tesseract<br/>imatge → text]
    T --> R2[Les mateixes regles]
  end
  E -- "PUT per roda, wifi local" --> A
```

- **El mòbil** llegeix el flanc sense xarxa (ML Kit), ensenya els camps per si cal corregir-ne algun i envia cada roda a l'ordinador.
- **L'ordinador** desa els vehicles, calcula l'informe i el mostra en una pàgina web que s'actualitza sola. Dos mòbils que entren la mateixa matrícula treballen sobre el mateix cotxe.
- **El script de correcció** és el mateix programa: rep imatges o text i torna un JSON per element. Com que ML Kit només existeix al mòbil, l'ordinador llegeix les fotos amb Tesseract i aplica les mateixes regles.

## Estat per nivells

| Nivell | Què hi ha | Què falta |
|---|---|---|
| 1 · Desxifra el codi | Regles en Python i Dart, amb 18 casos compartits | Més casos reals |
| 2 · Llegeix el flanc | ML Kit a l'app; Tesseract amb diverses variants d'imatge al servidor | Provar-ho amb fotos reals de Rodi |
| 3 · Profunditat | Entrada manual a l'app; càlcul amb moneda (`profunditat/moneda.py` i `prototip/moneda.html`) | Detecció automàtica de la moneda |
| 4 · Informe | Semàfor de Rodi, alineació, pressió, edat i recomanació per eix | Confirmar els llindars de taller amb Rodi |
| 5 · Volta de 360° | `detecta_danys()` torna una llista buida; el contracte ja té danys | El detector |

## Començar

Cal tenir [uv](https://docs.astral.sh/uv/), [Flutter](https://docs.flutter.dev/get-started/install) i Tesseract (`pacman -S tesseract tesseract-data-eng`, `apt install tesseract-ocr` o `brew install tesseract`).

```bash
make preparar     # dependències del servidor i de l'app
make test         # tots els tests
make servidor     # arrenca l'ordinador del taller i mostra l'adreça per als mòbils
make app          # instal·la i obre l'app al mòbil connectat per USB
```

`make` sol llista totes les ordres.

Per treballar sense wifi ni ordinador, `make app-sola`: els vehicles es guarden al mòbil (no es comparteixen amb altres mòbils) i l'informe es calcula allà mateix.

1. Arrenqueu el servidor. Mostra una línia com `Als mòbils (mateixa wifi): http://192.168.1.23:8000`.
2. A l'app, toqueu la targeta de connexió i escriviu aquesta adreça.
3. Obriu la mateixa adreça al navegador de l'ordinador per veure la pàgina del taller.

Feu servir un punt d'accés propi (el del portàtil o un mòbil). Les wifis d'esdeveniments sovint no deixen que dos aparells de la xarxa es vegin.

## Script de correcció

```bash
cd servidor
uv run rodi corregeix text "205/55 R16 91V 3423"            # Nivell 1, text directe
uv run rodi corregeix text ../dades/textos/                   # Nivell 1, un .txt per element
uv run rodi corregeix flanc ../dades/rodi/flancs/ --sortida ../resultats/flancs   # Nivell 2
uv run rodi corregeix profunditat ../dades/rodi/dibuix/      # Nivell 3
uv run rodi corregeix danys ../dades/rodi/videos/             # Nivell 5
```

Escriu una línia JSON per element a la sortida estàndard i, amb `--sortida`, un fitxer `.json` per element. Un element que falla torna `{"error": ...}` i no atura la resta. La forma del JSON és a `servidor/src/rodi/correccio/format_rodi.py`: quan Rodi ens digui el format exacte, només cal canviar aquest fitxer.

## Estructura

```
contracte/          el que el mòbil i l'ordinador han d'entendre igual (vegeu-ne el README)
servidor/           Python: API, pàgina del taller i script de correcció
  src/rodi/
    model.py        el contracte en Pydantic
    flanc/          Nivells 1 i 2: regles.py (text → camps) i ocr.py (Tesseract)
    profunditat/    Nivell 3: un mòdul per mètode de mesura (moneda.py)
    informe/        Nivell 4: regles de l'informe
    danys/          Nivell 5: detecta_danys()
    correccio/      script dels jutges: analitzadors i format de sortida
    api/            rutes FastAPI
    dades/          SQLite
    web/            pàgina del taller (amb el kit visual de Rodi)
  tests/
app/                Flutter (vegeu-ne el README)
prototip/           proves soltes: moneda.html mesura la profunditat marcant la foto
skills/rodi-visual/ identitat visual de Rodi: colors, components i normes
dades/              (no es puja) base de dades local i fotos de Rodi
repte/              enunciat del repte i presentació de Rodi (PDF)
```

## Com fer-lo créixer

Cada nivell és un mòdul amb una funció d'entrada. Per avançar-ne un, es canvia el seu mòdul i prou.

**Un camp nou al JSON.** Segueu els passos de [`contracte/README.md`](contracte/README.md). Els tests de contracte de tots dos costats fallen fins que tot coincideix.

**Una regla nova del Nivell 1.** Afegiu el cas a `contracte/casos_flanc.json`, i després canvieu `servidor/src/rodi/flanc/regles.py` i `app/lib/flanc/regles.dart` fins que passin tots dos.

**Un tipus nou per al script de correcció.** Escriviu la funció a `servidor/src/rodi/correccio/analitzadors.py` i afegiu-la a `ANALITZADORS`.

**Un mètode nou de profunditat.** Creeu un mòdul a `servidor/src/rodi/profunditat/` i feu-lo servir des de l'analitzador `profunditat`.

**El detector de danys.** Implementeu `detecta_danys()` a `servidor/src/rodi/danys/`. L'API, el script i el contracte ja treballen amb una llista de `Dany`.

**Una pantalla nova.** Creeu-la a `app/lib/pantalles/`. Si fa alguna cosa més que ensenyar dades, poseu la lògica en un controlador i proveu-lo com `test/controlador_roda_test.dart`.

## Convencions

- **Català** al codi del domini (noms, funcions i claus JSON) i a tot el que llegeix una persona. Sense accents als identificadors.
- **El contracte mana.** Primer `contracte/`, després els dos costats.
- **Funcions pures** per a les regles (flanc, informe, moneda): reben dades i tornen dades, sense xarxa ni fitxers. Es proven soles.
- **Cada canvi amb el seu test.** `make revisar` i `make test` han de passar abans de fusionar. La CI ho comprova a cada push.

## Serveis i llicències

- [ML Kit Text Recognition](https://developers.google.com/ml-kit/vision/text-recognition/v2) (Google), dins l'app, sense xarxa.
- [Tesseract](https://github.com/tesseract-ocr/tesseract), local a l'ordinador.
- Cap API al núvol.
- Lletra Fira Sans Condensed, llicència SIL OFL (`skills/rodi-visual/fonts/LICENSE`).

## Dades de Rodi

Les fotos, els vídeos i les dades de Rodi no es poden publicar ni reutilitzar fora de la HackEPS. Deseu-los a `dades/rodi/`, que no es puja al repositori. Si mai feu públic el repositori, abans traieu-ne la presentació de Rodi (el PDF).

## Preguntes obertes per a Rodi

1. Quin format exacte de JSON espera el corrector per a cada nivell?
2. Les fotos de la prova del Nivell 3 es faran amb el nostre protocol (moneda dins la ranura)? Com s'agrupen les 1 a 3 fotos d'un mateix pneumàtic?
3. Quins llindars de taller fan servir per a l'alineació, la pressió i l'edat del pneumàtic?
4. En quin format són les anotacions dels vídeos de 360°?
