import '../../dades/arxiu_fotos.dart';
import '../../dades/taller.dart';
import '../../danys/servei_volta.dart';
import 'controlador_volta.dart';

/// Les voltes de 360° de cada vehicle. El mòbil només en mira una alhora.
class Voltes {
  Voltes(this._taller, {ServeiVolta? servei, AnalitzaVolta? analitza})
    : _analitza = analitza ?? (servei ?? ServeiVolta()).analitza;

  final Taller _taller;
  final AnalitzaVolta _analitza;
  final _perVehicle = <String, ControladorVolta>{};

  ControladorVolta de(
    String vehicleId,
  ) => _perVehicle[vehicleId] ??= ControladorVolta(
    vehicleId: vehicleId,
    analitza: _analitza,
    desaFoto: desaFoto,
    desa: (nous) async {
      // El vehicle d'ara, no el de quan es va començar: potser ja té més rodes.
      final v = await _taller.vehicle(vehicleId);
      await _taller.desaDanys(vehicleId, substitueixVolta(v.danys, nous));
    },
  );

  /// Cert si s'està mirant el vídeo d'un altre vehicle.
  bool ocupadaPerUnAltre(String vehicleId) =>
      _perVehicle.entries.any((e) => e.key != vehicleId && e.value.mirant);
}
