# App Rodi Vision (Flutter)

La documentació del projecte és al [README principal](../README.md). Aquí només hi ha el que és propi de l'app.

```
lib/
├── main.dart              crea els serveis reals i arrenca l'app
├── app.dart               Serveis (el que les pantalles necessiten de fora) i MaterialApp
├── contracte/             mirall de contracte/: model.dart i taules.dart
├── flanc/                 regles.dart (Nivell 1) i lector_text.dart (ML Kit, Nivell 2)
├── dades/                 taller.dart: desa els vehicles al mòbil
├── core/                  tema de Rodi i format de números
├── widgets/               peces de pantalla reutilitzables
└── pantalles/             una carpeta per pantalla
    ├── inici/             matrícula i recents
    ├── vehicle/           el cotxe des de dalt, amb les quatre rodes
    ├── roda/              foto del flanc i profunditats d'una roda
    └── informe/           l'informe per al client
```

- **Lògica fora dels widgets.** Si una pantalla fa alguna cosa més que ensenyar dades, la lògica va a un controlador (`ChangeNotifier`), com `pantalles/roda/controlador_roda.dart`, i es prova sense càmera ni xarxa.
- **Dependències per constructor.** Les pantalles reben `Serveis`; als tests s'hi posen versions falses (`LectorFals`, `TallerFals`).
- **iOS:** implementat però ni compilat ni provat, perquè no tenim cap Mac ni cap iPhone. Les dependències van amb Swift Package Manager, sense CocoaPods. El codi natiu és a `ios/Runner/LectorVideo.swift` i `Baixades.swift`, i fa el mateix que `MainActivity.kt`: un canvi a un costat és un canvi a l'altre.
