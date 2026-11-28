import '../contracte/model.dart';
import 'client_taller.dart';

/// Per provar l'app sense l'ordinador del taller:
/// `flutter run --dart-define=SENSE_SERVIDOR=true`.
///
/// Els vehicles es guarden a la memòria i es perden en tancar l'app. L'informe no
/// hi és, perquè el calcula el servidor.
class TallerEnMemoria implements ClientTaller {
  final _vehicles = <String, Vehicle>{};

  @override
  Future<bool> salut() async => false;

  @override
  Future<List<Vehicle>> vehicles({String? matricula}) async => [
    for (final v in _vehicles.values)
      if (matricula == null || v.matricula == normalitzaMatricula(matricula)) v,
  ];

  @override
  Future<Vehicle> vehicle(String id) async =>
      _vehicles[id] ?? (throw const ErrorTaller('Aquest vehicle no existeix.'));

  @override
  Future<Vehicle> desaVehicle(Vehicle vehicle) async =>
      _vehicles[vehicle.id] = vehicle;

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
  Future<Informe> informe(String vehicleId) async => throw const ErrorTaller(
    "Mode sense servidor: l'informe el calcula l'ordinador del taller.",
  );
}
