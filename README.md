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
  <img alt="Android i iOS" src="https://img.shields.io/badge/plataforma-Android%20%7C%20iOS-F6D000?labelColor=36373A">
</p>

<p align="center">
  <a href="docs/demo/rodi-vision.mp4"><strong>▶ Mostrar demo</strong></a>
</p>

## El projecte

Rodi Motor Services ens repta a revisar l'entrada d'un vehicle (pneumàtics i danys) amb la càmera del mòbil, amb **menys de 3 minuts de dedicació**.

El destacable de Rodi Vision és que **tota la intel·ligència s'executa al mòbil**: no hi ha servidor ni crides a IA externes. Per tant, **revisar un vehicle no té cap cost d'API**, funciona sense cobertura al taller i les fotos del client no surten del telèfon.

Com que els models locals no són tan potents, s'utilitzen [tècniques per millorar-ne els resultats](docs/estrategies.md), com redreçar el text, votar entre diverses lectures o descartar reflexos. I si en algun cas [fallen](docs/qualitat.md#fins-on-ens-en-podem-fiar), l'usuari ho pot omplir o corregir a mà.

<p align="center">
  <img src="docs/com-funciona.svg" alt="La revisió en quatre passos, tots dins del mòbil: matrícula, pneumàtics, danys i informe" width="100%">
</p>

- **Flanc:** es passa el dit per sobre del text; l'app redreça la línia corbada i treu la mida, els índexs, el DOT i la marca.
- **Dibuix:** a mà, o amb la foto d'una moneda dins la ranura.
- **Danys:** l'app proposa el que veu al vídeo i el recepcionista ho repassa.
- **Informe:** semàfor per pneumàtic, recomanacions i PDF per al client.

Tot es pot corregir a mà. L'app és Flutter; un script en Python corregeix els casos dels jutges amb les mateixes regles, i la carpeta [`contracte/`](contracte/README.md) assegura que tots dos coincideixin.

Com que els models s'executen en local i, conseqüentment, són menys potents, els resultats **no són 100% fiables** i hi pot haver errors. Quan l'app no sap una resposta, **no se la inventa**: deixa el camp buit i l'usuari el pot omplir a mà. El que sí que proposa també s'ha de repassar, i es pot corregir o esborrar.

## El que hi ha al darrere

Tot s'executa al mòbil. Un model local té menys potència que un al núvol, i per això algunes parts demanen un gest de l'usuari, com repassar el text amb el dit:

| Repte | La nostra resposta |
|---|---|
| Text corbat, negre sobre negre | El dit el repassa, l'app el redreça i fa 18 lectures per línia, que es voten |
| Mesurar el dibuix sense eines | Geometria d'una moneda, també inclinada, amb controls que rebutgen les mesures dubtoses |
| Reflexos que semblen danys | Persistència, moviment, un segon model de peces i regles de coherència |
| Sense servidor | Models quantitzats i feina repartida en fils; el vídeo es mira en segon pla |
| Que l'app i el script diguin el mateix | Un contracte amb casos compartits i 370 tests automàtics |

El detall: [estratègies per millorar els resultats](docs/estrategies.md) i [qualitat i proves](docs/qualitat.md).

## Posada en marxa

**Sense compilar res**, als mòbils Android (7.0 o superior) es pot fer servir directament l'APK:

1. **[⬇ Baixeu l'APK de Rodi Vision](https://github.com/oriolescserr/hackeps26/releases/latest/download/rodi-vision.apk)** (198 MB) amb el mòbil.
2. Obriu-lo i permeteu *instal·lar apps desconegudes* si us ho demana.

**Per compilar-la**, cal [uv](https://docs.astral.sh/uv/), [Flutter](https://docs.flutter.dev/get-started/install), Tesseract i un mòbil Android o un iPhone. [mirar guia](docs/Instalacio.md)

```bash
make preparar     # dependències
make models       # model de danys (un sol cop)
make test         # tots els tests
make instalar     # instal·la l'app al mòbil Android
make instalar-ios # instal·la l'app a l'iPhone (cal un Mac amb Xcode)
cd script && uv run rodi corregeix flanc ../dades/rodi/flancs/   # també: text, profunditat, danys
```

> [!NOTE]
> L'app és per a **Android i iOS**. La versió d'Android està provada en un mòbil real. Com que a l'equip no tenim cap iPhone ni cap Mac, la d'iOS **no s'ha pogut compilar ni provar**: el codi i la configuració hi són, però no podem assegurar que funcioni. L'APK només serveix per a Android; a iOS s'ha de compilar amb Xcode ([com fer-ho](docs/Instalacio.md#ios)).

El model de peces del cotxe s'ha de demanar a l'equip ([detalls](app/assets/models/README.md)). 
## Més informació

Tota la documentació és a [`docs/`](docs/README.md):

- [Instal·lació](docs/Instalacio.md): compilar l'app i posar-la al mòbil.
- [Arquitectura](docs/arquitectura.md): com encaixen l'app, el script i el contracte.
- [Estratègies](docs/estrategies.md) i [qualitat i proves](docs/qualitat.md).
- [Com funciona cada part](docs/README.md#com-funciona-cada-part): pantalles, flanc, profunditat, danys, informe, dades i script.
- [Guia de desenvolupament](docs/desenvolupament.md): ordres, convencions i receptes per fer-hi canvis.

## Llicències i dades

El codi d'aquest projecte és [MIT](LICENSE). La llicència no cobreix el que és d'altres: els models, la lletra, les dades i la marca de Rodi, amb les condicions següents.

[ML Kit](https://developers.google.com/ml-kit/vision/text-recognition/v2) (condicions de Google), [Tesseract](https://github.com/tesseract-ocr/tesseract) (Apache-2.0), [ONNX Runtime](https://onnxruntime.ai/) (MIT), [model de danys](https://huggingface.co/sosa123454321/cekicin-damage-yolo11m-neg-onnx) (AGPL-3.0, entrenat només per a recerca), [model de peces](https://huggingface.co/shanexf/car-panel-yolo11s-seg-scratch) (sense llicència declarada) i Fira Sans Condensed ([SIL OFL](app/assets/fonts/LICENSE)). El nom i el logotip de Rodi són de Rodi Motor Services.

## L'equip

**Lorem Ipsum**, estudiants de la **Universitat de Lleida, Campus d'Igualada**:

- Oriol Escolà
- Albert Mas
- Marc Nicolas

HackEPS 2026 està organitzada per **LleidaHack**. El repte el proposa **Rodi Motor Services**.

<p align="center">
  <img src="app/assets/logo-hackeps.png" alt="HackEPS, 10a edició" width="220">
</p>
