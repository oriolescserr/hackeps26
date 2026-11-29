# Profunditat: mesurar el dibuix amb una moneda

Tornar a l'[índex](../README.md). Nivell 3 del repte.

Cada roda té tres zones (interior, centre i exterior). Cada una s'escriu a mà o es mesura amb una foto.

## La idea

La moneda es posa dreta dins la ranura. Té una mida coneguda (1 €: 23,25 mm; 2 €: 25,75 mm). Amb la vora que es veu es reconstrueix el cercle sencer. El tros de cercle que queda per sota de la línia de la goma és la fondària.

## Els passos

| Pas | Fitxer (`app/lib/profunditat/`) | Què fa |
|---|---|---|
| 1. Moneda sobre goma fosca | `detecta_cercle.dart` | Busca el disc clar: dona punts de la vora i la línia de la goma |
| 2. Si no, per l'anell daurat | `detecta_moneda.dart` | Busca l'el·lipse de la moneda d'1 €, també inclinada |
| 3. La línia de la goma | `detecta_goma.dart` | La ratlla fosca que surt de la moneda (després del pas 2) |
| 4. Redreçar | `ellipse.dart` | Una moneda inclinada es torna a fer rodona |
| 5. Càlcul | `moneda.dart` | Ajust del cercle i fondària en mm |
| Foto de l'informe | `marca_foto.dart` | Dibuixa el cercle i la goma sobre la foto |

Si no es troba res de fiable, els punts es marquen a mà. La detecció prefereix no proposar res abans que mesurar amb una moneda mal trobada.

## Controls del resultat

| Control | Límit |
|---|---|
| El cercle és rodó | error d'ajust de 0,3 mm com a màxim |
| La fondària és possible | de -0,3 a 12 mm |
| La moneda es veu prou gran | 300 px de diàmetre o més |

Són a `ControladorMoneda` (app) i a `profunditat/mesura.py` (script).

## Al script

Els mateixos mètodes en Python, a `script/src/rodi/profunditat/`. La diferència: no hi ha marcatge a mà, així que una zona que no es veu clara queda a `null` amb el motiu. `mesura.py` agrupa les fotos per pneumàtic i treu la zona del nom del fitxer (vegeu [el script](script.md)).

## Com canviar-ho

- **Un llindar de detecció:** canvieu-lo als dos costats i proveu-ho amb fotos reals. No hi ha casos compartits que avisin si divergeixen.
- **Els llindars del semàfor:** són a `contracte/taules.json`, no aquí.

Tests: `moneda_test`, `detecta_cercle_test`, `detecta_moneda_test`, `script/tests/test_moneda.py` i `test_profunditat_fotos.py`.
