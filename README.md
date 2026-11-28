<h1 align="center">
  <img src="docs/rodi-vision.svg" alt="Rodi Vision" width="100%">
</h1>

<p align="center">
  <strong>La revisió d'entrada del vehicle al taller, 100% local al mòbil i sense cost d'IA externa.</strong><br>
  Repte de Rodi Motor Services | HackEPS 2026, 10a edició | Equip <strong>Lorem Ipsum</strong>
</p>

<p align="center">
  <img alt="Versió 1.0.0" src="https://img.shields.io/badge/versi%C3%B3-1.0.0-F6D000?labelColor=36373A">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-app-F6D000?labelColor=36373A&logo=flutter&logoColor=white">
  <img alt="Python 3.12 o superior" src="https://img.shields.io/badge/Python-3.12%2B-F6D000?labelColor=36373A&logo=python&logoColor=white">
  <img alt="Android" src="https://img.shields.io/badge/plataforma-Android-F6D000?labelColor=36373A&logo=android&logoColor=white">
</p>

## El projecte

Rodi Motor Services ens repta a revisar l'entrada d'un vehicle (pneumàtics i danys) amb la càmera del mòbil, amb **menys de 3 minuts de dedicació**.

El destacable de Rodi Vision és que **tota la intel·ligència s'executa al mòbil**: no hi ha servidor ni crides a IA externes. Per tant, **revisar un vehicle no té cap cost d'API**, funciona sense cobertura al taller i les fotos del client no surten del telèfon.

<p align="center">
  <img src="docs/com-funciona.svg" alt="La revisió en quatre passos, tots dins del mòbil: matrícula, pneumàtics, danys i informe" width="100%">
</p>

- **Flanc:** es passa el dit per sobre del text; l'app redreça la línia corbada i treu la mida, els índexs, el DOT i la marca.
- **Dibuix:** a mà, o amb la foto d'una moneda dins la ranura.
- **Danys:** l'app proposa el que veu al vídeo i el recepcionista ho repassa.
- **Informe:** semàfor per pneumàtic, recomanacions i PDF per al client.

Tot es pot corregir a mà. L'app és Flutter; un script en Python corregeix els casos dels jutges amb les mateixes regles, i la carpeta [`contracte/`](contracte/README.md) assegura que tots dos coincideixin.

## Estat per nivells

| Nivell | Fet | Falta |
|---|---|---|
| 1 \| Codi del pneumàtic | Regles a l'app i al script | Més casos reals |
| 2 \| Foto del flanc | Lectura a l'app i al script | Més proves amb fotos reals |
| 3 \| Profunditat | A l'app, a mà o amb moneda | La mesura automàtica al script |
| 4 \| Informe | Semàfor, recomanacions i PDF | Confirmar els llindars amb Rodi |
| 5 \| Volta de 360° | Danys detectats dins del mòbil (Android) | Millorar l'encert del model |

## Cronologia

Construït durant la HackEPS, el 28 de novembre de 2026: primera versió (14:06) → dades al mòbil (16:46) → moneda automàtica (17:02) → **fora el servidor** (19:01) → flanc amb el dit (20:22) → versió 1.0.0 (23:18) → danys del 360°.

## Posada en marxa

Cal [uv](https://docs.astral.sh/uv/), [Flutter](https://docs.flutter.dev/get-started/install), Tesseract i un mòbil Android.

```bash
make preparar     # dependències
make models       # model de danys (un sol cop)
make test         # tots els tests
make instalar     # instal·la l'app al mòbil
cd script && uv run rodi corregeix flanc ../dades/rodi/flancs/   # també: text, danys
```

El model de peces del cotxe s'ha de demanar a l'equip ([detalls](app/assets/models/LLEGEIX.md)). Per desenvolupar-hi, vegeu la [guia de desenvolupament](docs/desenvolupament.md).

## Llicències i dades

[ML Kit](https://developers.google.com/ml-kit/vision/text-recognition/v2) (condicions de Google), [Tesseract](https://github.com/tesseract-ocr/tesseract) (Apache-2.0), [ONNX Runtime](https://onnxruntime.ai/) (MIT), [model de danys](https://huggingface.co/sosa123454321/cekicin-damage-yolo11m-neg-onnx) (AGPL-3.0, entrenat només per a recerca), [model de peces](https://huggingface.co/shanexf/car-panel-yolo11s-seg-scratch) (sense llicència declarada) i Fira Sans Condensed ([SIL OFL](skills/rodi-visual/fonts/LICENSE)). El nom i el logotip de Rodi són de Rodi Motor Services.

> [!IMPORTANT]
> Les dades de Rodi no es poden publicar ni reutilitzar fora de la HackEPS. Van a `dades/`, que no es puja. Abans de fer públic el repositori, traieu-ne la presentació de Rodi.

## L'equip

**Lorem Ipsum**, estudiants de la **Universitat de Lleida, Campus d'Igualada**:

- Oriol Escolà
- Albert Mas
- Marc Nicolas

HackEPS 2026 està organitzada per **LleidaHack**. El repte el proposa **Rodi Motor Services**.

<p align="center">
  <img src="app/assets/logo-hackeps.png" alt="HackEPS, 10a edició" width="220">
</p>
