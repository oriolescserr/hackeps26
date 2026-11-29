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
