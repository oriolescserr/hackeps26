# Dades

Tornar a l'[índex](../README.md).

## El model

La definició viva és [`contracte/vehicle.exemple.json`](../../contracte/vehicle.exemple.json), explicada al [README del contracte](../../contracte/README.md).

```
Vehicle
├── id, matricula, creat, actualitzat
├── pneumatics: DE, DD, PE, PD
│     └── flanc, text_ocr, profunditat_mm, origen
└── danys: zona, tipus, origen, confianca, foto
```

El codi és a `app/lib/contracte/model.dart` i `script/src/rodi/model.py`. El del script rebutja camps desconeguts, per avisar de seguida si divergeixen.

Les taules (índexs, llindars, marques, models, mides i danys) són a `contracte/taules.json`. El script el llegeix en arrencar; l'app en porta la còpia `taules.dart`.

## Què es desa al mòbil

| Què | On | Qui ho fa |
|---|---|---|
| Els vehicles | `SharedPreferences`, clau `vehicles_locals`, un JSON per vehicle | `dades/taller.dart` |
| Fotos del flanc i de la moneda per a l'informe | `files/fotos/informe_<vehicle>_<roda>_...` | `dades/fotos_locals.dart` |
| Fotos dels danys | `files/fotos/dany_<vehicle>_...`; el camí va a `Dany.foto` | `dades/arxiu_fotos.dart` |
| Models ONNX copiats dels assets | `models/` | `danys/detector.dart` |

Les fotos del flanc i de la moneda no surten al JSON.

## Regles que cal respectar

- **Tota escriptura passa pel `Taller`**: `desaVehicle`, `desaPneumatic` o `desaDanys`. Les dues últimes no trepitgen la resta del vehicle.
- **El nom de cada foto lligada a un vehicle porta el seu id.** És com s'esborren totes.
- **Els vehicles caduquen** al cap d'un any del registre, amb les seves fotos.
- **El camí de la carpeta pot canviar** (iOS, en actualitzar). `ambFotosA` el refà en llegir.
- Els errors que ha de veure el recepcionista són `ErrorTaller`.

Per afegir un camp, seguiu [els passos del contracte](../../contracte/README.md#afegir-un-camp).
