import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferències del mòbil que sobreviuen entre sessions.
class Configuracio extends ChangeNotifier {
  Configuracio._(this._prefs, this._urlServidor);

  static const _clauUrl = 'url_servidor';
  static const urlPerDefecte = 'http://192.168.1.100:8000';

  final SharedPreferences _prefs;
  String _urlServidor;

  /// L'adreça de l'ordinador del taller. `rodi serveix` la mostra en arrencar.
  String get urlServidor => _urlServidor;

  static Future<Configuracio> carrega() async {
    final prefs = await SharedPreferences.getInstance();
    return Configuracio._(prefs, prefs.getString(_clauUrl) ?? urlPerDefecte);
  }

  Future<void> canviaUrlServidor(String url) async {
    var neta = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (!neta.startsWith('http')) neta = 'http://$neta';
    _urlServidor = neta;
    await _prefs.setString(_clauUrl, neta);
    notifyListeners();
  }
}
