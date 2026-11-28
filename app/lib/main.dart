import 'package:flutter/material.dart';

import 'app.dart';
import 'core/configuracio.dart';
import 'dades/client_taller.dart';
import 'dades/taller_en_memoria.dart';
import 'flanc/lector_text.dart';
import 'flanc/preparador_imatge.dart';

/// Per provar l'app al mòbil sense l'ordinador del taller.
const _senseServidor = bool.fromEnvironment('SENSE_SERVIDOR');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final configuracio = await Configuracio.carrega();
  final serveis = Serveis(
    configuracio: configuracio,
    taller: _senseServidor
        ? TallerEnMemoria()
        : ClientTaller(urlBase: () => configuracio.urlServidor),
    lector: LectorTextMlKit(),
    preparador: PreparadorImatgeReal(),
  );
  runApp(RodiApp(serveis: serveis));
}
