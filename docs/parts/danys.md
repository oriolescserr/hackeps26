# Danys: la volta de 360°

Tornar a l'[índex](../README.md). Nivell 5 del repte.

Hi ha dues maneres d'apuntar un dany: gravar una volta al cotxe i deixar que l'app proposi, o fer una foto i encerclar-lo. El recepcionista sempre pot treure el que sobri.

## Els models

| Fitxer (`app/assets/models/`) | Què diu |
|---|---|
| `model_quant.onnx` | On hi ha un dany i de quin tipus |
| `peces_quant.onnx` | Quines peces del cotxe es veuen |

Vegeu [com aconseguir-los](../../app/assets/models/README.md). El SHA-256 es comprova en carregar-los. App i script fan servir els mateixos fitxers.

## Del vídeo a la llista

```
vídeo ─→ 2 fotogrames per segon ─→ detector (2 retalls per fotograma)
      ─→ seguiment ─→ persistència ─→ reflexos ─→ peça i costat ─→ fusió ─→ danys
```

1. **Retalls:** dos quadrats del costat curt, un a cada punta del fotograma.
2. **Seguiment:** s'uneixen les deteccions del mateix dany, comptant quant s'ha mogut la peça (`moviment`).
3. **Persistència:** un sol fotograma mai no és un dany; si la confiança és baixa, en calen més.
4. **Reflexos:** el que no es mou amb la peça es descarta.
5. **On és:** es tria el fotograma més clar i es mira quina peça hi ha a sota i de quin costat és. Un dany impossible (vidre trencat sobre la xapa) es descarta.
6. **Fusió:** el mateix dany vist en una altra passada és una sola fila.
7. **Foto:** el fotograma retallat amb una anella groga.

## Fitxers

| A l'app (`app/lib/danys/`) | Al script (`script/src/rodi/danys/`) | Què hi ha |
|---|---|---|
| `analitzador.dart` | `__init__.py` | El recorregut sencer |
| `regles.dart` | `regles.py` | Les decisions (funcions pures) |
| `moviment.dart` | `moviment.py` | Quant es mou la peça |
| `detector.dart` | `detector.py` | Els models ONNX |
| `imatge.dart` | `__init__.py`, `detector.py` | Píxels: tensor, grisos i foto marcada |
| `lector_video.dart` | `video.py` | Fotogrames |
| `servei_volta.dart` | — | Carrega els models el primer cop |
| — | `avaluacio.py` | Compara amb les files anotades d'un vídeo |

L'estat a la pantalla és a `pantalles/danys/controlador_volta.dart`. En acabar, els danys del vídeo anterior (`origen: detector`) se substitueixen; els fets a mà es queden.

## Com canviar-ho

- **Un llindar:** `danys.llindars` de `contracte/taules.json` i la còpia `llindarsDanys` de `taules.dart`.
- **Una regla:** el cas a `contracte/casos_danys.json`, després `regles.py` i `regles.dart`.
- **El nom d'una peça o d'un tipus:** també a `taules.json`.
- **El model:** vegeu la [guia de desenvolupament](../desenvolupament.md#com-fer-créixer-el-projecte).

Per mirar els resultats amb vídeos reals:

```bash
cd script && RODI_VIDEOS=1 uv run pytest tests/test_danys_videos.py   # a l'ordinador, triga minuts
make proves-a142                                                      # al mòbil connectat
```

Tests ràpids: `danys_regles_test`, `controlador_volta_test`, `voltes_test`, `pantalla_encercla_test` i `script/tests/test_danys_regles.py`.
