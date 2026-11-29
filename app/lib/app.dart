import 'package:flutter/material.dart';

import 'core/tema.dart';
import 'dades/taller.dart';
import 'flanc/lector_text.dart';
import 'flanc/preparador_imatge.dart';
import 'pantalles/danys/voltes.dart';
import 'pantalles/inici/pantalla_inici.dart';
import 'widgets/easter_egg.dart';

/// Tot el que les pantalles necessiten de fora. Es crea un cop a main.dart i es
/// passa per constructor: als tests s'hi posen versions falses.
class Serveis {
  const Serveis({
    required this.taller,
    required this.lector,
    required this.preparador,
    this.voltes,
  });

  final Taller taller;
  final LectorText lector;
  final PreparadorImatge preparador;

  /// Null on el vídeo de 360° no es pot llegir (fora d'Android i d'iOS).
  final Voltes? voltes;
}

class RodiApp extends StatelessWidget {
  const RodiApp({super.key, required this.serveis});

  final Serveis serveis;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Rodi Vision',
    theme: temaRodi(),
    debugShowCheckedModeBanner: false,
    // Easter egg: lorem ipsum a totes les pantalles.
    builder: (context, child) => AmbitEasterEgg(child: child!),
    home: PantallaInici(serveis: serveis),
  );
}
