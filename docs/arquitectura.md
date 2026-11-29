# Arquitectura

Tornar a l'[índex](README.md).

## Dues peces i un contracte

```
              contracte/   (JSON, taules i casos de prova)
             /          \
        app/              script/
   Flutter, al mòbil    Python, a l'ordinador
   és el producte       corregeix els casos dels jutges
```

No hi ha servidor. L'app ho calcula tot al mòbil i el script ho fa tot a l'ordinador. No es parlen entre ells: el que els manté d'acord és `contracte/`, que tots dos proven.

## El recorregut d'una revisió

1. **Matrícula.** Es crea el vehicle, o es continua el que ja tenia aquella matrícula.
2. **Rodes.** Per a cada una, el [flanc](parts/flanc.md) i la [profunditat](parts/profunditat.md).
3. **Danys.** [Vídeo de 360°](parts/danys.md) o fotos encerclades amb el dit.
4. **Informe.** Es [calcula](parts/informe.md) a partir del vehicle desat; no es desa.

Tot el que és automàtic es pot corregir o escriure a mà.

## Les capes de l'app

| Carpeta de `app/lib/` | Què hi ha | Pot tocar fitxers, càmera o plugins? |
|---|---|---|
| `contracte/` | Model i taules | No |
| `flanc/`, `profunditat/`, `danys/`, `informe/` | La lògica de cada part | Només les vores: `lector_text`, `preparador_imatge`, `detector`, `lector_video`, `servei_volta` |
| `dades/` | Desar i llegir al mòbil | Sí |
| `pantalles/` | Pantalles i els seus controladors | Les pantalles, sí; els controladors reben el que necessiten |
| `core/`, `widgets/` | Tema, formats i peces reutilitzables | No |

Les regles són **funcions pures**: reben dades i tornen dades. Així es proven sense mòbil.

## Dependències

`main.dart` crea els serveis reals i els posa a `Serveis` (`app.dart`), que passa de pantalla en pantalla pel constructor. No hi ha cap gestor d'estat extern: les pantalles fan servir `setState` i `ChangeNotifier`.

| A `Serveis` | Real | Als tests |
|---|---|---|
| `taller` | `Taller` sobre `SharedPreferences` | Valors de prova de `SharedPreferences` |
| `lector` | `LectorTextMlKit` | Un lector fals |
| `preparador` | `PreparadorImatgeReal` | `SenseVariants` |
| `voltes` | `Voltes`, només a Android i iOS | Null, o una anàlisi falsa |

## Codi natiu

Dues coses no les fa Flutter i van per un `MethodChannel`:

| Canal | Per a què | Android | iOS |
|---|---|---|---|
| `rodi/video` | Treure fotogrames d'un vídeo | `MainActivity.kt` | `LectorVideo.swift` |
| `rodi/baixades` | Triar on es desa un fitxer | `MainActivity.kt` | `Baixades.swift` |

Un canvi a un costat és un canvi a l'altre. La versió d'iOS no s'ha pogut compilar ni provar.

## Codi duplicat a posta

Aquests parells fan el mateix en dos llenguatges. Un canvi a un és un canvi a l'altre.

| Python (`script/src/rodi/`) | Dart (`app/lib/`) | Què ho vigila |
|---|---|---|
| `model.py` | `contracte/model.dart` | `vehicle.exemple.json` |
| `contracte.py` (llegeix el JSON) | `contracte/taules.dart` (còpia) | `taules_test.dart` |
| `flanc/regles.py` | `flanc/regles.dart` | `casos_flanc.json` |
| `danys/regles.py` | `danys/regles.dart` | `casos_danys.json` |
| `danys/moviment.py` | `danys/moviment.dart` | `casos_danys.json` |
| `profunditat/{moneda,ellipse,detecta_*}.py` | `profunditat/*.dart` | Tests de cada costat, sense casos compartits |
