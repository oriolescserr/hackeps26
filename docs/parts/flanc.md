# Flanc: llegir el lateral del pneumàtic

Tornar a l'[índex](../README.md). Nivells 1 i 2 del repte.

El resultat és un `DadesFlanc`: marca, mida, índex de càrrega i de velocitat, data (DOT), marques especials (XL, M+S...) i avisos del que falta.

## A l'app

```
foto ─→ el dit repassa el text ─→ franja redreçada ─→ ML Kit ─┐
  └──→ versions de la foto sencera ─→ ML Kit ─────────────────┤
                                                              ↓
              regles (text → camps) ─→ votació ─→ caselles editables
```

| Pas | Fitxer (`app/lib/`) | Què fa |
|---|---|---|
| Traç del dit | `flanc/desenrotlla.dart` | Ajusta un arc al traç i passa la franja corbada a recta |
| Versions | `flanc/preparador_imatge.dart` | Contrast, inversió, girs i escales per donar més oportunitats a l'OCR |
| OCR | `flanc/lector_text.dart` | ML Kit al mòbil, darrere la interfície `LectorText` |
| Regles | `flanc/regles.dart` | Del text als camps |
| Votació | `flanc/consens.dart` | Cada camp per separat: guanya el valor que surt a més fotos |
| Dubtes | `flanc/dubtes.dart` | Quan una S pot ser 5 o 6, proposa les mides possibles |
| Estat | `pantalles/roda/controlador_roda.dart` | Ho lliga tot |

L'ordre ho és tot: les línies repassades amb el dit surten de seguida i la foto sencera es llegeix després.

## Les regles

`llegeixText` no falla mai: el que no troba queda a null i genera un avís.

- Les confusions típiques de l'OCR (`O`→0, `S`→5, `B`→8...) només es corregeixen on s'espera una xifra.
- La mida ha de ser possible: amplada de 125 a 355 acabada en 0 o 5, perfil de 25 a 85, llanta de 10 a 24.
- El DOT són quatre xifres: setmana i any (`3423` és la setmana 34 de 2023). No es pot ser del futur.
- La marca es busca pel nom, tolerant alguna lletra equivocada, o pel model (`EfficientGrip` → Goodyear).

## Correccions a mà

El que s'escriu en una casella queda marcat: una foto nova no ho trepitja. L'origen de la dada passa a ser `ocr`, `corregit` o `manual`.

## Al script

`flanc/regles.py` és el bessó de les regles. `flanc/ocr.py` fa servir Tesseract en comptes de ML Kit, prova variants i rotacions, i es queda la lectura amb més camps. El traç, la votació i els dubtes només són a l'app.

## Com canviar-ho

- **Una regla:** primer el cas a `contracte/casos_flanc.json`, després `regles.py` i `regles.dart`.
- **Una marca, un model o una mida:** `contracte/taules.json` i la còpia `app/lib/contracte/taules.dart`.
- **Millorar l'OCR del mòbil:** el banc de proves és `app/integration_test/ocr_proves_test.dart` (les instruccions són a la capçalera). Proveu-ho al mòbil real, perquè ML Kit no funciona a l'ordinador.

Tests: `regles_flanc_test`, `consens_test`, `desenrotlla_test`, `dubtes_test`, `preparador_imatge_test`, `controlador_roda_test` i `script/tests/test_flanc_regles.py`.
