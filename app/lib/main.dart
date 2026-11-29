import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'dades/arxiu_fotos.dart';
import 'dades/taller.dart';
import 'flanc/lector_text.dart';
import 'flanc/preparador_imatge.dart';
import 'pantalles/danys/voltes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final taller = Taller(
    await SharedPreferences.getInstance(),
    esborraFotos: esborraFotosVehicle,
    carpetaFotos: (await carpetaFotos()).path,
  );
  final serveis = Serveis(
    taller: taller,
    lector: LectorTextMlKit(),
    preparador: PreparadorImatgeReal(),
    voltes: Platform.isAndroid || Platform.isIOS ? Voltes(taller) : null,
  );
  runApp(RodiApp(serveis: serveis));
}
