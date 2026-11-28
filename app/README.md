# App Rodi Vision (Flutter)

La documentació del projecte és al [README principal](../README.md). Aquí només hi ha el que és propi de l'app.

```
lib/
├── main.dart              crea els serveis reals i arrenca l'app
├── app.dart               Serveis (el que les pantalles necessiten de fora) i MaterialApp
├── contracte/             mirall de contracte/: model.dart i taules.dart
├── flanc/                 regles.dart (Nivell 1) i lector_text.dart (ML Kit, Nivell 2)
├── dades/                 client_taller.dart: parla amb l'ordinador del taller
├── core/                  configuració, tema de Rodi i format de números
├── widgets/               peces de pantalla reutilitzables
└── pantalles/             una carpeta o fitxer per pantalla
    ├── inici.dart         matrícula i connexió
    ├── vehicle.dart       el cotxe des de dalt, amb les quatre rodes
    ├── roda/              foto del flanc i profunditats d'una roda
    └── informe.dart       l'informe per al client
```

- **Lògica fora dels widgets.** Si una pantalla fa alguna cosa més que ensenyar dades, la lògica va a un controlador (`ChangeNotifier`), com `pantalles/roda/controlador_roda.dart`, i es prova sense càmera ni xarxa.
- **Dependències per constructor.** Les pantalles reben `Serveis`; als tests s'hi posen versions falses (`LectorFals`, `MockClient`).
- **iOS:** configurat però no provat. Si ML Kit no compila, pugeu la versió mínima d'iOS al Podfile.
