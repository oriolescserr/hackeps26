import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../contracte/model.dart';

/// Un error que es pot ensenyar tal qual al recepcionista.
class ErrorTaller implements Exception {
  const ErrorTaller(this.missatge);
  final String missatge;

  @override
  String toString() => missatge;
}

/// Parla amb l'ordinador del taller (servidor/src/rodi/api/rutes.py).
class ClientTaller {
  ClientTaller({required this._urlBase, http.Client? client})
    : _http = client ?? http.Client();

  static const _temps = Duration(seconds: 6);
  static const _capcaleres = {'Content-Type': 'application/json'};

  final String Function() _urlBase;
  final http.Client _http;

  /// Cert si el taller és dins del mòbil i no cal cap connexió.
  bool get local => false;

  Future<bool> salut() async {
    try {
      await _peticio(() => _http.get(_uri('/salut')));
      return true;
    } on ErrorTaller {
      return false;
    }
  }

  /// Amb `matricula`, els vehicles amb aquesta matrícula: així dos mòbils
  /// treballen sobre el mateix cotxe.
  Future<List<Vehicle>> vehicles({String? matricula}) async {
    final query = matricula == null ? null : {'matricula': matricula};
    final json =
        await _peticio(() => _http.get(_uri('/api/vehicles', query))) as List;
    return [for (final v in json) Vehicle.fromJson(v as Json)];
  }

  Future<Vehicle> vehicle(String id) async => Vehicle.fromJson(
    await _peticio(() => _http.get(_uri('/api/vehicles/$id'))) as Json,
  );

  Future<Vehicle> desaVehicle(Vehicle vehicle) async => Vehicle.fromJson(
    await _put('/api/vehicles/${vehicle.id}', vehicle.toJson()) as Json,
  );

  /// Desa una sola roda sense tocar les altres.
  Future<Vehicle> desaPneumatic(
    String vehicleId,
    Posicio posicio,
    Pneumatic pneumatic,
  ) async => Vehicle.fromJson(
    await _put(
      '/api/vehicles/$vehicleId/pneumatics/${posicio.codi}',
      pneumatic.toJson(),
    ) as Json,
  );

  Future<Informe> informe(String vehicleId) async => Informe.fromJson(
    await _peticio(() => _http.get(_uri('/api/vehicles/$vehicleId/informe')))
        as Json,
  );

  Uri _uri(String cami, [Map<String, String>? query]) {
    final uri = Uri.parse('${_urlBase()}$cami');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  Future<Object?> _put(String cami, Json cos) => _peticio(
    () => _http.put(_uri(cami), headers: _capcaleres, body: jsonEncode(cos)),
  );

  Future<Object?> _peticio(Future<http.Response> Function() fes) async {
    final http.Response resposta;
    try {
      resposta = await fes().timeout(_temps);
    } on Exception {
      throw ErrorTaller(
        "No es pot connectar amb l'ordinador del taller (${_urlBase()}). "
        'Comproveu que el mòbil és a la mateixa wifi.',
      );
    }
    if (resposta.statusCode >= 400) {
      throw ErrorTaller(
        "L'ordinador del taller ha respost ${resposta.statusCode}: "
        '${utf8.decode(resposta.bodyBytes)}',
      );
    }
    return jsonDecode(utf8.decode(resposta.bodyBytes));
  }
}
