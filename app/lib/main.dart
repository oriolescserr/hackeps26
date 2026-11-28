import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/configuracio.dart';
import 'dades/client_taller.dart';
import 'dades/taller_local.dart';
import 'flanc/lector_text.dart';
import 'flanc/preparador_imatge.dart';

/// Per defecte tot és al mòbil. El servidor només entra si es demana
/// (`--dart-define=SENSE_SERVIDOR=false`), per si el mode local dona problemes.
const _senseServidor = bool.fromEnvironment(
  'SENSE_SERVIDOR',
  defaultValue: true,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final configuracio = await Configuracio.carrega();
  final serveis = Serveis(
    configuracio: configuracio,
    taller: _senseServidor
        ? TallerLocal(await SharedPreferences.getInstance())
        : ClientTaller(urlBase: () => configuracio.urlServidor),
    lector: LectorTextMlKit(),
    preparador: PreparadorImatgeReal(),
  );
  runApp(RodiApp(serveis: serveis));
}
