# Rodi Vision

App de revisió d'entrada de pneumàtics per a la HackEPS 2026. Mòbil Flutter (`app/`) i ordinador del taller en Python (`servidor/`). El context complet és al `README.md`.

## Regles

- **El contracte mana.** `contracte/` és la font única del JSON, les taules i els casos del Nivell 1. Un canvi de dades comença allà i després toca `servidor/src/rodi/model.py` i `app/lib/contracte/model.dart`.
- **Regles bessones.** `servidor/src/rodi/flanc/regles.py` i `app/lib/flanc/regles.dart` fan el mateix. Un canvi a una és un canvi a l'altra, amb el cas afegit a `contracte/casos_flanc.json`. També ho són `servidor/src/rodi/informe/regles.py` i `app/lib/informe/regles.dart` (l'informe sense servidor).
- **Català** als identificadors del domini, a les claus JSON i als textos; sense accents als identificadors.
- **Funcions pures** per a les regles: reben dades i tornen dades. La xarxa, els fitxers i la càmera queden a les vores (`api/`, `dades/`, `correccio/`, `pantalles/`).
- **Lògica de pantalla en controladors** `ChangeNotifier`, provats sense càmera ni xarxa.
- **Fet** vol dir `make revisar` i `make test` en verd.
- Les dades de Rodi viuen a `dades/` i es queden fora del repositori.
- La interfície segueix `skills/rodi-visual/SKILL.md`.
