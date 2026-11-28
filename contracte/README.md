# Contracte

El que el mòbil i l'ordinador han d'entendre igual. Si canvieu alguna cosa d'aquí, canvieu primer aquests fitxers i després els dos costats: els tests de tots dos fallaran fins que coincideixin.

| Fitxer | Què és | Qui el fa servir |
|---|---|---|
| `vehicle.exemple.json` | Un vehicle complet, amb tots els camps. És la definició viva del JSON. | `servidor/tests/test_contracte.py`, `app/test/model_test.dart` |
| `casos_flanc.json` | Textos de flanc amb el resultat esperat (Nivell 1). | `servidor/tests/test_flanc_regles.py`, `app/test/regles_flanc_test.dart` |
| `taules.json` | Índexs de càrrega i velocitat, llindars del semàfor, marques i marques especials (XL, M+S...). | El servidor el llegeix en arrencar. L'app en té una còpia a `app/lib/contracte/taules.dart`, comprovada per `app/test/taules_test.dart`. |

## El vehicle

- `id`: UUID que genera el mòbil. Permet repetir un enviament sense crear duplicats.
- `matricula`: en majúscules i sense espais ni guions (`1234KLM`).
- `creat` i `actualitzat`: els posa el servidor.
- `pneumatics`: un objecte per posició. Les rodes que encara no s'han fet no hi surten.
  - `DE` davanter esquerre, `DD` davanter dret, `PE` posterior esquerre, `PD` posterior dret.
- Cada pneumàtic:
  - `flanc`: el que s'ha llegit del lateral (Nivells 1 i 2).
  - `text_ocr`: el text cru de la foto, per poder revisar errors.
  - `profunditat_mm`: interior, centre i exterior (Nivell 3).
  - `origen`: d'on ve cada dada: `ocr`, `corregit` (l'OCR i una persona l'ha esmenat), `manual` o `foto` (mesurada amb la moneda).
- `danys`: llista de danys (Nivell 5). `origen` és `manual` o `detector`. `foto` és el camí local de la foto feta a mà, o null.

L'informe (Nivell 4) no es desa: el servidor el calcula cada vegada a `GET /api/vehicles/{id}/informe`, així sempre coincideix amb les dades. La versió sense servidor el calcula al mòbil amb les mateixes regles (`app/lib/informe/regles.dart`).

## Afegir un camp

1. Afegiu-lo a `vehicle.exemple.json`.
2. Afegiu-lo al model del servidor (`servidor/src/rodi/model.py`) i al de l'app (`app/lib/contracte/model.dart`).
3. Passeu `make test`. Els dos tests de contracte comproven que l'exemple es llegeix i es torna a escriure igual.

Si incrementeu `versio_contracte`, feu-ho als tres llocs alhora.
