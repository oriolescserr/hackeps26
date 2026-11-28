import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../contracte/model.dart';
import '../informe/regles.dart';

/// Un error que es pot ensenyar tal qual al recepcionista.
class ErrorTaller implements Exception {
  const ErrorTaller(this.missatge);
  final String missatge;

  @override
  String toString() => missatge;
}

/// El taller: els vehicles es guarden al mòbil i no surten d'allà.
class Taller {
  Taller(this._prefs) {
    for (final text in _prefs.getStringList(_clau) ?? const <String>[]) {
      final vehicle = Vehicle.fromJson(jsonDecode(text) as Json);
      _vehicles[vehicle.id] = vehicle;
    }
  }

  static const _clau = 'vehicles_locals';

  final SharedPreferences _prefs;

  /// En ordre de desat: l'últim tocat al final.
  final _vehicles = <String, Vehicle>{};

  /// Els últims desats, primer. Amb `matricula`, només els d'aquesta matrícula.
  Future<List<Vehicle>> vehicles({String? matricula}) async => [
    for (final v in _vehicles.values.toList().reversed)
      if (matricula == null || v.matricula == normalitzaMatricula(matricula)) v,
  ];

  Future<Vehicle> vehicle(String id) async =>
      _vehicles[id] ?? (throw const ErrorTaller('Aquest vehicle no existeix.'));

  Future<Vehicle> desaVehicle(Vehicle vehicle) async {
    _vehicles.remove(vehicle.id);
    _vehicles[vehicle.id] = vehicle;
    await _prefs.setStringList(_clau, [
      for (final v in _vehicles.values) jsonEncode(v.toJson()),
    ]);
    return vehicle;
  }

  /// Desa una sola roda sense tocar les altres.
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

  Future<Informe> informe(String vehicleId) async =>
      generaInforme(await vehicle(vehicleId));
}
