import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../contracte/model.dart';
import '../informe/regles.dart';
import 'client_taller.dart';

/// El taller dins del mòbil. És el mode per defecte: sense wifi ni ordinador.
/// El servidor només es fa servir amb `--dart-define=SENSE_SERVIDOR=false`.
///
/// Els vehicles es guarden al mòbil i no es comparteixen amb ningú.
class TallerLocal implements ClientTaller {
  TallerLocal(this._prefs) {
    for (final text in _prefs.getStringList(_clau) ?? const <String>[]) {
      final vehicle = Vehicle.fromJson(jsonDecode(text) as Json);
      _vehicles[vehicle.id] = vehicle;
    }
  }

  static const _clau = 'vehicles_locals';

  final SharedPreferences _prefs;

  /// En ordre de desat: l'últim tocat al final.
  final _vehicles = <String, Vehicle>{};

  @override
  bool get local => true;

  @override
  Future<bool> salut() async => true;

  /// Els últims desats, primer.
  @override
  Future<List<Vehicle>> vehicles({String? matricula}) async => [
    for (final v in _vehicles.values.toList().reversed)
      if (matricula == null || v.matricula == normalitzaMatricula(matricula)) v,
  ];

  @override
  Future<Vehicle> vehicle(String id) async =>
      _vehicles[id] ?? (throw const ErrorTaller('Aquest vehicle no existeix.'));

  @override
  Future<Vehicle> desaVehicle(Vehicle vehicle) async {
    _vehicles.remove(vehicle.id);
    _vehicles[vehicle.id] = vehicle;
    await _prefs.setStringList(_clau, [
      for (final v in _vehicles.values) jsonEncode(v.toJson()),
    ]);
    return vehicle;
  }

  @override
  Future<Vehicle> desaPneumatic(
    String vehicleId,
    Posicio posicio,
    Pneumatic pneumatic,
  ) async {
    final v = await vehicle(vehicleId);
    return desaVehicle(
      Vehicle(
        id: v.id,
        matricula: v.matricula,
        pneumatics: {...v.pneumatics, posicio: pneumatic},
        danys: v.danys,
      ),
    );
  }

  @override
  Future<Informe> informe(String vehicleId) async =>
      generaInforme(await vehicle(vehicleId));
}
