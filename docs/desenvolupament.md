# Guia de desenvolupament

Tornar a l'[índex](README.md).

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
repte/                enunciat del repte i presentació de Rodi
docs/                 documentació i imatges del README
dades/                (no es puja) fotos i vídeos de Rodi
```

Com funciona cada part s'explica a l'[índex de la documentació](README.md); el script, a [la seva pàgina](parts/script.md).

## Desenvolupament

```bash
make revisar      # lint i format, sense canviar res
make format       # formata tot el codi
make test         # tests del script (pytest) i de l'app (flutter test)
```

Un canvi està **fet** quan `make revisar` i `make test` passen.

**Convencions.** Català als identificadors del domini, a les claus JSON i als textos; sense accents als identificadors. Cada canvi, amb el seu test.

### Com fer créixer el projecte

- **Un camp nou al JSON.** Seguiu els passos de [`contracte/README.md`](../contracte/README.md). Els tests de contracte dels dos costats fallen fins que tot coincideix.
- **Una regla nova del flanc.** Afegiu el cas a `contracte/casos_flanc.json` i canvieu `script/src/rodi/flanc/regles.py` i `app/lib/flanc/regles.dart` fins que passin tots dos.
- **Un tipus nou per al script.** Escriviu la funció a `script/src/rodi/correccio/analitzadors.py` i afegiu-la a `ANALITZADORS`.
- **Un mètode nou de profunditat.** Creeu un mòdul a `script/src/rodi/profunditat/` i feu-lo servir des de l'analitzador `profunditat`.
- **Un altre model de danys.** El mateix fitxer, `app/assets/models/model_quant.onnx`, serveix l'app i el script. Per canviar-lo, poseu el fitxer nou i el seu SHA-256 (`Makefile`, `danys/detector.py` i `detector.dart`) i passeu `make proves-a142`. Les regles (`regles.py` i `regles.dart`) són bessones i tenen els casos a `contracte/casos_danys.json`.
- **Una pantalla nova.** Creeu-la a `app/lib/pantalles/`. Si fa alguna cosa més que ensenyar dades, poseu la lògica en un controlador i proveu-lo com `app/test/controlador_roda_test.dart`.
