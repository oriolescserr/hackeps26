# Script de correcció

Tornar a l'[índex](../README.md).

Funciona a l'ordinador, a part de l'app: rep text, imatges o vídeos i torna un JSON per element.

## Ordres

```bash
cd script
uv run rodi corregeix text "205/55 R16 91V 3423"             # Nivell 1, text directe
uv run rodi corregeix text ../dades/textos/                  # Nivell 1, un .txt per element
uv run rodi corregeix flanc ../dades/rodi/flancs/ --sortida ../resultats/flancs   # Nivell 2
uv run rodi corregeix profunditat ../dades/rodi/dibuix/      # Nivell 3
uv run rodi corregeix danys ../dades/rodi/videos/            # Nivell 5
```

Cal tenir Tesseract instal·lat per a `flanc`, i els models per a `danys` (`make models`).

## Com funciona

| Fitxer (`script/src/rodi/`) | Què fa |
|---|---|
| `cli.py` | La línia d'ordres |
| `correccio/__init__.py` | Converteix les carpetes en elements, els analitza i desa els JSON |
| `correccio/analitzadors.py` | Un analitzador per tipus |
| `correccio/format_rodi.py` | La forma del JSON de sortida |
| `config.py` | On són el contracte, els models i els resultats |
| `flanc/`, `profunditat/`, `danys/` | La lògica de cada nivell |

Escriu una línia JSON per element a la sortida estàndard i, amb `--sortida`, un `.json` per element. Un element que falla torna `{"error": ...}` i no atura la resta.

Les rutes es poden canviar amb les variables `RODI_CONTRACTE` i `RODI_RESULTATS`.

## Elements de profunditat

Un element és un pneumàtic: una subcarpeta (`roda1/interior.jpg`, `roda1/centre.jpg`, `roda1/exterior.jpg`) o les fotos amb el mateix prefix (`roda1_interior.jpg`...). Si hi ha tres fotos sense zona al nom, es prenen per ordre com a interior, centre i exterior, i surt un avís. Cada foto ha de tenir una moneda d'1 € dreta dins la ranura.

## Afegir un tipus

Escriviu una funció a `analitzadors.py` que rebi l'element i torni un diccionari, i afegiu-la a `ANALITZADORS` i `EXTENSIONS`. Si un element pot ser més d'un fitxer, també a `AGRUPADORS`.

Si Rodi demana un altre format de sortida, només cal canviar `format_rodi.py`.
