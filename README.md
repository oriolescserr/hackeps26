<h1 align="center">
  <img src="docs/rodi-vision.svg" alt="Rodi Vision" width="100%">
</h1>

<p align="center">
  <strong>La revisió d'entrada del vehicle al taller, feta amb el mòbil i sense servidor.</strong><br>
  Repte de Rodi Motor Services · HackEPS 2026, 10a edició · Equip <strong>Lorem Ipsum</strong>
</p>

<p align="center">
  <img alt="Versió 1.0.0" src="https://img.shields.io/badge/versi%C3%B3-1.0.0-F6D000?labelColor=36373A">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-app-F6D000?labelColor=36373A&logo=flutter&logoColor=white">
  <img alt="Python 3.12 o superior" src="https://img.shields.io/badge/Python-3.12%2B-F6D000?labelColor=36373A&logo=python&logoColor=white">
  <img alt="Android" src="https://img.shields.io/badge/plataforma-Android-F6D000?labelColor=36373A&logo=android&logoColor=white">
</p>

## Contingut

- [El repte](#el-repte)
- [Una revisió, pas a pas](#una-revisió-pas-a-pas)
- [Estat per nivells](#estat-per-nivells)
- [Com està fet](#com-està-fet)
- [Cronologia](#cronologia)
- [Posada en marxa](#posada-en-marxa)
- [Script de correcció](#script-de-correcció)
- [Estructura del repositori](#estructura-del-repositori)
- [Desenvolupament](#desenvolupament)
- [Privacitat i dades](#privacitat-i-dades)
- [Tecnologies i llicències](#tecnologies-i-llicències)
- [Preguntes obertes per a Rodi](#preguntes-obertes-per-a-rodi)
- [L'equip](#lequip)

## El repte

Moltes revisions d'entrada al taller encara es fan a mà. Rodi Motor Services proposa una aplicació que, amb la càmera del mòbil, analitzi els pneumàtics, detecti danys al vehicle i doni al client un informe clar, amb **menys de 3 minuts de dedicació per vehicle**.

**Rodi Vision** és la nostra resposta: el recepcionista escriu la matrícula, repassa les quatre rodes, fa la volta al cotxe i lliura l'informe. Tot es calcula dins del mòbil: no hi ha servidor, les fotos no en surten i no cal xarxa.

## Una revisió, pas a pas

```mermaid
flowchart LR
  A[1 · Matrícula] --> B[2 · Pneumàtics<br/>flanc i dibuix]
  B --> C[3 · Cos del cotxe<br/>danys]
  C --> D[4 · Informe<br/>PDF per al client]
```

1. **Matrícula.** S'obre una revisió nova o es recupera un vehicle recent.
2. **Flanc de cada roda.** Es fa una foto i es passa el dit per sobre del text. L'app redreça la línia corbada, la llegeix i omple la mida, l'índex de càrrega i velocitat, el DOT i la marca. Tot es pot corregir a mà.
3. **Dibuix.** Mil·límetres a les zones interior, central i exterior, escrits a mà o mesurats amb una foto d'una moneda dins la ranura.
4. **Cos del cotxe.** Es grava o es tria un vídeo de 360°. L'app proposa els danys, el recepcionista treu el que no toqui i afegeix amb una foto el que falti.
5. **Informe.** Semàfor per pneumàtic, recomanacions i PDF per compartir, imprimir o desar.

## Estat per nivells

| Nivell | Punts | Què hi ha | Què falta |
|---|---:|---|---|
| 1 · Desxifra el codi | 100 | Regles bessones en Python i Dart, amb casos compartits | Més casos reals |
| 2 · Llegeix el flanc | 200 | ML Kit a l'app; Tesseract amb diverses variants d'imatge al script | Provar-ho amb més fotos reals |
| 3 · Quant dibuix queda? | 300 | A l'app, entrada manual i mesura amb moneda, amb detecció de la moneda i de la goma | La detecció automàtica al script de correcció |
| 4 · Informe per al client | 200 | Semàfor de Rodi, alineació, pressió, edat i recomanació per eix; PDF | Confirmar els llindars de taller amb Rodi |
| 5 · La volta de 360° | 400 | Vídeo gravat o triat → danys amb fotograma, zona i tipus, dins del mòbil; el script fa servir el mateix model ONNX | Millorar l'encert: el model publicat confon emblemes i vidres i no veu prou ratllades |

## Com està fet

```mermaid
flowchart TB
  subgraph M [Mòbil · Flutter]
    direction LR
    F[Foto del flanc] --> OCR[ML Kit] --> RF[Regles del flanc]
    P[Foto amb moneda] --> RP[Geometria de la moneda]
    V[Vídeo de 360°] --> ON[ONNX Runtime] --> RD[Regles de danys]
    RF --> DB[(Dades al mòbil)]
    RP --> DB
    RD --> DB
    DB --> I[Informe i PDF]
  end
  K[[contracte/<br/>JSON, taules i casos]]
  subgraph S [Script de correcció · Python]
    direction LR
    IMG[Imatges, text o vídeo] --> AN[Tesseract · ONNX] --> R2[Les mateixes regles] --> J[Un JSON per element]
  end
  K -.-> M
  K -.-> S
```

- **El contracte mana.** `contracte/` és la font única de la forma del JSON, les taules i els casos de prova. L'app i el script es comproven contra els mateixos fitxers.
- **Regles bessones.** Les regles del flanc i dels danys existeixen en Dart i en Python i han de donar el mateix resultat.
- **Funcions pures.** Les regles reben dades i tornen dades. La càmera, els fitxers i la xarxa queden a les vores.
- **Lògica en controladors.** Les pantalles amb lògica la tenen en un `ChangeNotifier`, que es prova sense càmera ni xarxa.
- **Lectura del flanc.** La línia que marca el dit defineix un arc; l'app el converteix en una franja recta abans de passar-la a l'OCR.
- **Identitat de Rodi.** Colors, tipografia i components surten de [`skills/rodi-visual/`](skills/rodi-visual/SKILL.md).

## Cronologia

El projecte s'ha construït durant la HackEPS, el 28 de novembre de 2026.

| Hora | Fita |
|---|---|
| 11:49 | Enunciat del repte, primer README i identitat visual |
| 14:06 | Primera versió |
| 16:46 | Informe local, pantalla de danys i dades al mòbil |
| 17:02 | L'app troba sola la moneda a la foto |
| 19:01 | S'elimina el servidor: tot passa al mòbil |
| 20:22 | Lectura del flanc passant el dit per sobre del text |
| 22:02 | Els vehicles s'esborren al cap d'un any |
| 23:18 | Retocs de les pantalles, informació de l'app i versió 1.0.0 |
| Després | Volta de 360° amb detecció de danys dins del mòbil |

## Posada en marxa

### Requisits

- [uv](https://docs.astral.sh/uv/), amb Python 3.12 o superior.
- [Flutter](https://docs.flutter.dev/get-started/install), canal estable.
- Tesseract: `pacman -S tesseract tesseract-data-eng`, `apt install tesseract-ocr` o `brew install tesseract`.
- Un mòbil Android connectat per USB. iOS està configurat però no s'ha provat, i la volta de 360° només funciona a Android.

### Instal·lació

```bash
make preparar     # dependències del script i de l'app
make models       # el model de danys (un sol cop)
make test         # tots els tests
make app          # executa l'app al mòbil connectat
make instalar     # instal·la la release sense esborrar les dades del mòbil
```

`make` sol llista totes les ordres.

> [!NOTE]
> Els models ONNX no es pugen al repositori. `make models` baixa el de danys i en comprova el SHA-256; el de peces del cotxe (`peces_quant.onnx`) s'ha de demanar a l'equip. Vegeu [`app/assets/models/LLEGEIX.md`](app/assets/models/LLEGEIX.md).

## Script de correcció

Funciona en local, a part de l'app: rep imatges, text o vídeos i torna un JSON per element. Com que ML Kit només existeix al mòbil, llegeix les fotos amb Tesseract i aplica les mateixes regles.

```bash
cd script
uv run rodi corregeix text "205/55 R16 91V 3423"             # Nivell 1, text directe
uv run rodi corregeix text ../dades/textos/                  # Nivell 1, un .txt per element
uv run rodi corregeix flanc ../dades/rodi/flancs/ --sortida ../resultats/flancs   # Nivell 2
uv run rodi corregeix profunditat ../dades/rodi/dibuix/      # Nivell 3 (pendent)
uv run rodi corregeix danys ../dades/rodi/videos/            # Nivell 5
```

Escriu una línia JSON per element a la sortida estàndard i, amb `--sortida`, un fitxer `.json` per element. Un element que falla torna `{"error": ...}` i no atura la resta. La forma del JSON és a `script/src/rodi/correccio/format_rodi.py`: si Rodi demana un altre format, només cal canviar aquest fitxer.

## Estructura del repositori

```
app/                  app Flutter (vegeu-ne el README)
script/               script de correcció en Python
  src/rodi/
    model.py          el contracte en Pydantic
    flanc/            Nivells 1 i 2: regles.py (text → camps) i ocr.py (Tesseract)
    profunditat/      Nivell 3: un mòdul per mètode de mesura
    danys/            Nivell 5: detecció, regles i models ONNX
    correccio/        analitzadors i format de sortida
  tests/
contracte/            el que l'app i el script han d'entendre igual
skills/rodi-visual/   identitat visual de Rodi
prototip/             proves soltes: mesura amb moneda al navegador
repte/                enunciat del repte i presentació de Rodi
docs/                 imatges d'aquest README
dades/                (no es puja) fotos i vídeos de Rodi
```

## Desenvolupament

```bash
make revisar      # lint i format, sense canviar res
make format       # formata tot el codi
make test         # tests del script (pytest) i de l'app (flutter test)
```

Un canvi està **fet** quan `make revisar` i `make test` passen. La CI els comprova a cada push.

**Convencions.** Català als identificadors del domini, a les claus JSON i als textos; sense accents als identificadors. Cada canvi, amb el seu test.

<details>
<summary><strong>Com fer créixer el projecte</strong></summary>

- **Un camp nou al JSON.** Seguiu els passos de [`contracte/README.md`](contracte/README.md). Els tests de contracte dels dos costats fallen fins que tot coincideix.
- **Una regla nova del flanc.** Afegiu el cas a `contracte/casos_flanc.json` i canvieu `script/src/rodi/flanc/regles.py` i `app/lib/flanc/regles.dart` fins que passin tots dos.
- **Un tipus nou per al script.** Escriviu la funció a `script/src/rodi/correccio/analitzadors.py` i afegiu-la a `ANALITZADORS`.
- **Un mètode nou de profunditat.** Creeu un mòdul a `script/src/rodi/profunditat/` i feu-lo servir des de l'analitzador `profunditat`.
- **Un altre model de danys.** El mateix fitxer, `app/assets/models/model_quant.onnx`, serveix l'app i el script. Per canviar-lo, poseu el fitxer nou i el seu SHA-256 (`Makefile`, `danys/detector.py` i `detector.dart`) i passeu `make proves-a142`. Les regles (`regles.py` i `regles.dart`) són bessones i tenen els casos a `contracte/casos_danys.json`.
- **Una pantalla nova.** Creeu-la a `app/lib/pantalles/`. Si fa alguna cosa més que ensenyar dades, poseu la lògica en un controlador i proveu-lo com `app/test/controlador_roda_test.dart`.

</details>

## Privacitat i dades

- Les dades dels vehicles i les fotos es queden al mòbil. Cap API al núvol.
- Els vehicles s'esborren, amb les seves fotos, al cap d'un any.

> [!IMPORTANT]
> Les fotos, els vídeos i les dades de Rodi no es poden publicar ni reutilitzar fora de la HackEPS. Deseu-los a `dades/`, que no es puja al repositori. Abans de fer públic el repositori, traieu-ne la presentació de Rodi (el PDF).

## Tecnologies i llicències

| Peça | On | Llicència o condicions |
|---|---|---|
| [Flutter](https://flutter.dev/) | App | BSD-3-Clause |
| [ML Kit Text Recognition](https://developers.google.com/ml-kit/vision/text-recognition/v2) | App, sense xarxa | Condicions de Google |
| [Tesseract](https://github.com/tesseract-ocr/tesseract) | Script | Apache-2.0 |
| [ONNX Runtime](https://onnxruntime.ai/) | App i script | MIT |
| [Model de danys YOLO11m](https://huggingface.co/sosa123454321/cekicin-damage-yolo11m-neg-onnx) | App i script | AGPL-3.0, entrenat amb CarDD (només recerca): val per a la HackEPS, no per a un producte |
| [Model de peces del cotxe](https://huggingface.co/shanexf/car-panel-yolo11s-seg-scratch) | App i script | Sense llicència declarada: no es puja |
| Fira Sans Condensed | Lletra de l'app | [SIL OFL](skills/rodi-visual/fonts/LICENSE) |

El nom i el logotip de Rodi són de Rodi Motor Services.

## Preguntes obertes per a Rodi

1. Quin format exacte de JSON espera el corrector per a cada nivell?
2. Les fotos de la prova del Nivell 3 es faran amb el nostre protocol (moneda dins la ranura)? Com s'agrupen les d'un mateix pneumàtic?
3. Quins llindars de taller fan servir per a l'alineació, la pressió i l'edat del pneumàtic?
4. Als PDF dels vídeos de 360°, algunes files semblen peces de fàbrica (un sensor d'aparcament, una junta): compten com a dany?

## L'equip

**Lorem Ipsum**, estudiants de la **Universitat de Lleida, Campus d'Igualada**:

- Oriol Escolà
- Albert Mas
- Marc Nicolas

HackEPS 2026 està organitzada per **LleidaHack**. El repte el proposa **Rodi Motor Services**.

<p align="center">
  <img src="app/assets/logo-hackeps.png" alt="HackEPS, 10a edició" width="220">
</p>
