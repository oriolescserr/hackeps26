import 'package:flutter/material.dart';

import 'core/configuracio.dart';
import 'core/tema.dart';
import 'dades/client_taller.dart';
import 'flanc/lector_text.dart';
import 'flanc/preparador_imatge.dart';
import 'pantalles/inici/pantalla_inici.dart';

/// Tot el que les pantalles necessiten de fora. Es crea un cop a main.dart i es
/// passa per constructor: als tests s'hi posen versions falses.
class Serveis {
  const Serveis({
    required this.configuracio,
    required this.taller,
    required this.lector,
    required this.preparador,
  });

  final Configuracio configuracio;
  final ClientTaller taller;
  final LectorText lector;
  final PreparadorImatge preparador;
}

class RodiApp extends StatelessWidget {
  const RodiApp({super.key, required this.serveis});

  final Serveis serveis;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Rodi Vision',
    theme: temaRodi(),
    debugShowCheckedModeBanner: false,
    home: PantallaInici(serveis: serveis),
  );
}
