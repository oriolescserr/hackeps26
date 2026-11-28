import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'dades/arxiu_fotos.dart';
import 'dades/taller.dart';
import 'danys/servei_volta.dart';
import 'flanc/lector_text.dart';
import 'flanc/preparador_imatge.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final serveis = Serveis(
    taller: Taller(
      await SharedPreferences.getInstance(),
      esborraFotos: esborraFotosVehicle,
    ),
    lector: LectorTextMlKit(),
    preparador: PreparadorImatgeReal(),
    volta: Platform.isAndroid ? ServeiVolta() : null,
  );
  runApp(RodiApp(serveis: serveis));
}
