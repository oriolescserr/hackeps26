# Guia de desenvolupament

Tornar al [README](../README.md).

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
docs/                 imatges d'aquest README
dades/                (no es puja) fotos i vídeos de Rodi
```

## Script de correcció

Funciona en local, a part de l'app: rep imatges, text o vídeos i torna un JSON per element. Com que ML Kit només existeix al mòbil, llegeix les fotos amb Tesseract i aplica les mateixes regles.

```bash
cd script
uv run rodi corregeix text "205/55 R16 91V 3423"             # Nivell 1, text directe
uv run rodi corregeix text ../dades/textos/                  # Nivell 1, un .txt per element
uv run rodi corregeix flanc ../dades/rodi/flancs/ --sortida ../resultats/flancs   # Nivell 2
uv run rodi corregeix profunditat ../dades/rodi/dibuix/      # Nivell 3
uv run rodi corregeix danys ../dades/rodi/videos/            # Nivell 5
```

Al Nivell 3, un element és un pneumàtic: una subcarpeta (`roda1/interior.jpg`, `roda1/centre.jpg`, `roda1/exterior.jpg`) o les fotos amb el mateix prefix (`roda1_interior.jpg`...). La zona surt del nom; si hi ha tres fotos sense zona al nom, es prenen per ordre com a interior, centre i exterior, i surt un avís. Cada foto ha de tenir una moneda d'1 € dreta dins la ranura. Si la moneda o la goma no es veuen clares, aquella zona queda a `null` amb el motiu.

Escriu una línia JSON per element a la sortida estàndard i, amb `--sortida`, un fitxer `.json` per element. Un element que falla torna `{"error": ...}` i no atura la resta. La forma del JSON és a `script/src/rodi/correccio/format_rodi.py`: si Rodi demana un altre format, només cal canviar aquest fitxer.

## Desenvolupament

```bash
make revisar      # lint i format, sense canviar res
make format       # formata tot el codi
make test         # tests del script (pytest) i de l'app (flutter test)
```

Un canvi està **fet** quan `make revisar` i `make test` passen. La CI els comprova a cada push.

**Convencions.** Català als identificadors del domini, a les claus JSON i als textos; sense accents als identificadors. Cada canvi, amb el seu test.

### Com fer créixer el projecte

- **Un camp nou al JSON.** Seguiu els passos de [`contracte/README.md`](../contracte/README.md). Els tests de contracte dels dos costats fallen fins que tot coincideix.
- **Una regla nova del flanc.** Afegiu el cas a `contracte/casos_flanc.json` i canvieu `script/src/rodi/flanc/regles.py` i `app/lib/flanc/regles.dart` fins que passin tots dos.
- **Un tipus nou per al script.** Escriviu la funció a `script/src/rodi/correccio/analitzadors.py` i afegiu-la a `ANALITZADORS`.
- **Un mètode nou de profunditat.** Creeu un mòdul a `script/src/rodi/profunditat/` i feu-lo servir des de l'analitzador `profunditat`.
- **Un altre model de danys.** El mateix fitxer, `app/assets/models/model_quant.onnx`, serveix l'app i el script. Per canviar-lo, poseu el fitxer nou i el seu SHA-256 (`Makefile`, `danys/detector.py` i `detector.dart`) i passeu `make proves-a142`. Les regles (`regles.py` i `regles.dart`) són bessones i tenen els casos a `contracte/casos_danys.json`.
- **Una pantalla nova.** Creeu-la a `app/lib/pantalles/`. Si fa alguna cosa més que ensenyar dades, poseu la lògica en un controlador i proveu-lo com `app/test/controlador_roda_test.dart`.

## Preguntes obertes per a Rodi

1. Quin format exacte de JSON espera el corrector per a cada nivell?
2. Les fotos de la prova del Nivell 3 es faran amb el nostre protocol (moneda dins la ranura)? Com s'agrupen les d'un mateix pneumàtic?
3. Quins llindars de taller fan servir per a l'alineació, la pressió i l'edat del pneumàtic?
4. Als PDF dels vídeos de 360°, algunes files semblen peces de fàbrica (un sensor d'aparcament, una junta): compten com a dany?
