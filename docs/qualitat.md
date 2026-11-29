# Qualitat i proves

Tornar a l'[índex](README.md).

## Com ho comprovem

| Nivell | Què | Com s'executa |
|---|---|---|
| Tests automàtics | 231 a l'app i 139 al script (29 de novembre de 2026) | `make test` |
| Casos compartits | Els mateixos JSON per a Dart i Python: 23 de flanc i les regles de danys | Dins de `make test` |
| Lint i format | `ruff`, `flutter analyze`, `dart format` | `make revisar` |
| Imatges sintètiques | Monedes de fondària coneguda, per validar la geometria | Dins de `make test` |
| Vídeos reals, ordinador | Comparació amb els danys anotats | `RODI_VIDEOS=1 uv run pytest tests/test_danys_videos.py` |
| Vídeos reals, mòbil | Danys, temps per pas i memòria, en mode avió | `make proves-a142` |
| OCR al mòbil | Camps trobats per imatge i versió | `app/integration_test/ocr_proves_test.dart` |

## Com mesurem l'encert dels danys

No n'hi ha prou amb veure caixes. Per a cada vídeo anotem tres llistes:

- **obligatòries:** danys que s'han de trobar;
- **prohibides:** falsos coneguts (un reflex) que no han de sortir;
- **neutres:** dubtosos, que no compten ni a favor ni en contra.

A més, cada vídeo té un màxim de falsos positius. Es compara zona, tipus i instant (`danys/avaluacio.py`). Les anotacions són dades de Rodi i no es publiquen.

## Fins on ens en podem fiar

Com que els models s'executen en local i, conseqüentment, són menys potents que els del núvol, els resultats no són 100% fiables i hi pot haver errors. En el flanc i el dibuix, quan l'app no sap una resposta no se la inventa: deixa el camp buit i l'usuari el pot omplir a mà. En els danys, pot deixar-se'n algun o proposar-ne un que no ho és: l'usuari pot afegir els que falten i esborrar els que sobren.
