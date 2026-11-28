import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/contracte/model.dart';
import 'package:rodi_vision/dades/client_taller.dart';
import 'package:rodi_vision/dades/taller_en_memoria.dart';

void main() {
  test('sense servidor: crea, desa rodes i troba per matrícula', () async {
    final taller = TallerEnMemoria();
    final nou = await taller.desaVehicle(Vehicle.nou('1234KLM'));
    await taller.desaPneumatic(nou.id, Posicio.de, const Pneumatic());
    await taller.desaPneumatic(nou.id, Posicio.pd, const Pneumatic());

    final trobat = (await taller.vehicles(matricula: '1234-klm')).single;
    expect(trobat.pneumatics.keys, [Posicio.de, Posicio.pd]);
    expect(() => taller.informe(nou.id), throwsA(isA<ErrorTaller>()));
  });
}
