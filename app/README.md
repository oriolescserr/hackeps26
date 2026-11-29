# App Rodi Vision (Flutter)

La documentació del projecte és al [README principal](../README.md). Aquí només hi ha el que és propi de l'app.

```
lib/
├── main.dart              crea els serveis reals i arrenca l'app
├── app.dart               Serveis (el que les pantalles necessiten de fora) i MaterialApp
├── contracte/             mirall de contracte/: model.dart i taules.dart
├── flanc/                 de la foto del lateral a les dades (Nivells 1 i 2)
├── profunditat/           mesura del dibuix amb una moneda (Nivell 3)
├── informe/               semàfor, recomanacions i PDF (Nivell 4)
├── danys/                 la volta de 360° (Nivell 5)
├── dades/                 el que es desa al mòbil: vehicles i fotos
├── core/                  tema de Rodi, formats i progrés
├── widgets/               peces de pantalla reutilitzables
└── pantalles/             una carpeta per pantalla
```

Com funciona cada part: [documentació](../docs/README.md).

- **Lògica fora dels widgets.** Si una pantalla fa alguna cosa més que ensenyar dades, la lògica va a un controlador (`ChangeNotifier`), com `pantalles/roda/controlador_roda.dart`, i es prova sense càmera ni xarxa.
- **Dependències per constructor.** Les pantalles reben `Serveis`; als tests s'hi posen versions falses (`LectorFals`, `TallerFals`).
- **iOS:** implementat però ni compilat ni provat, perquè no tenim cap Mac ni cap iPhone. Les dependències van amb Swift Package Manager, sense CocoaPods. El codi natiu és a `ios/Runner/LectorVideo.swift` i `Baixades.swift`, i fa el mateix que `MainActivity.kt`: un canvi a un costat és un canvi a l'altre.
