import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../contracte/model.dart';
import '../informe/regles.dart';
import 'fotos_locals.dart';

/// Un error que es pot ensenyar tal qual al recepcionista.
class ErrorTaller implements Exception {
  const ErrorTaller(this.missatge);
  final String missatge;

  @override
  String toString() => missatge;
}

/// El taller: els vehicles es guarden al mòbil i no surten d'allà.
/// Al cap d'un any de registrar-los s'esborren sols.
class Taller {
  Taller(
    this._prefs, {
    DateTime Function()? ara,
    this.esborraFotos,
    String? carpetaFotos,
  }) : _ara = ara ?? DateTime.now {
    for (final text in _prefs.getStringList(_clau) ?? const <String>[]) {
      final llegit = Vehicle.fromJson(jsonDecode(text) as Json);
      final vehicle = carpetaFotos == null
          ? llegit
          : ambFotosA(llegit, carpetaFotos);
      // Els desats abans que hi hagués data comencen a comptar ara.
      _vehicles[vehicle.id] = _ambData(vehicle);
    }
  }

  static const _clau = 'vehicles_locals';

  final SharedPreferences _prefs;
  final DateTime Function() _ara;

  /// Treu del mòbil les fotos d'un vehicle esborrat.
  final Future<void> Function(String vehicleId)? esborraFotos;

  /// En ordre de desat: l'últim tocat al final.
  final _vehicles = <String, Vehicle>{};

  /// Els últims desats, primer. Amb `matricula`, només els d'aquesta matrícula.
  Future<List<Vehicle>> vehicles({String? matricula}) async {
    await _esborraCaducats();
    return [
      for (final v in _vehicles.values.toList().reversed)
        if (matricula == null || v.matricula == normalitzaMatricula(matricula))
          v,
    ];
  }

  Future<Vehicle> vehicle(String id) async =>
      _vehicles[id] ?? (throw const ErrorTaller('Aquest vehicle no existeix.'));

  Future<Vehicle> desaVehicle(Vehicle vehicle) async {
    final desat = _ambData(vehicle);
    _vehicles.remove(desat.id);
    _vehicles[desat.id] = desat;
    await _escriu();
    return desat;
  }

  Future<void> _escriu() => _prefs.setStringList(_clau, [
    for (final v in _vehicles.values) jsonEncode(v.toJson()),
  ]);

  /// Posa la data de registre si encara no en té.
  Vehicle _ambData(Vehicle v) => v.creat != null
      ? v
      : Vehicle(
          id: v.id,
          matricula: v.matricula,
          creat: _ara().toUtc().toIso8601String(),
          actualitzat: v.actualitzat,
          pneumatics: v.pneumatics,
          danys: v.danys,
        );

  /// Esborra els vehicles registrats fa més d'un any. També desa les dates
  /// acabades de posar, perquè el compte no torni a començar.
  Future<void> _esborraCaducats() async {
    final ara = _ara().toUtc();
    final limit = DateTime.utc(
      ara.year - 1,
      ara.month,
      ara.day,
      ara.hour,
      ara.minute,
      ara.second,
    );
    final caducats = [
      for (final v in _vehicles.values)
        if (DateTime.tryParse(v.creat!)?.isBefore(limit) ?? false) v.id,
    ];
    caducats.forEach(_vehicles.remove);
    await _escriu();
    for (final id in caducats) {
      await esborraFotos?.call(id);
    }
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
        creat: v.creat,
        actualitzat: v.actualitzat,
        pneumatics: {...v.pneumatics, posicio: pneumatic},
        danys: v.danys,
      ),
    );
  }

  /// Desa els danys sense tocar les rodes.
  Future<Vehicle> desaDanys(String vehicleId, List<Dany> danys) async {
    final v = await vehicle(vehicleId);
    return desaVehicle(
      Vehicle(
        id: v.id,
        matricula: v.matricula,
        creat: v.creat,
        actualitzat: v.actualitzat,
        pneumatics: v.pneumatics,
        danys: danys,
      ),
    );
  }

  Future<Informe> informe(String vehicleId) async =>
      generaInforme(await vehicle(vehicleId));
}
