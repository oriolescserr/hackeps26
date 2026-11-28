import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/contracte/model.dart';
import 'package:rodi_vision/core/progres.dart';

Pneumatic get _feta => const Pneumatic(profunditatMm: Profunditat(centre: 4));

void main() {
  test('les rodes són un sol pas, fet només amb les quatre', () {
    final vehicle = Vehicle(
      id: '6f1c2a9e-3b4d-4c8e-9a1f-2d3e4f5a6b7c',
      matricula: '1234KLM',
      pneumatics: {Posicio.de: _feta, Posicio.dd: _feta, Posicio.pe: _feta},
    );
    final aMig = progresDe(vehicle);
    expect(aMig.fets, {Pas.matricula});
    expect(aMig.actual, Pas.rodes);

    final totes = progresDe(
      Vehicle(
        id: vehicle.id,
        matricula: vehicle.matricula,
        pneumatics: {...vehicle.pneumatics, Posicio.pd: _feta},
      ),
    );
    expect(totes.fets, {Pas.matricula, Pas.rodes});
    expect(totes.actual, Pas.danys);
  });

  test('una foto de dany marca el pas i deixa l\'informe com a actual', () {
    final vehicle = Vehicle(
      id: '6f1c2a9e-3b4d-4c8e-9a1f-2d3e4f5a6b7c',
      matricula: '1234KLM',
      pneumatics: {for (final p in Posicio.values) p: _feta},
      danys: const [Dany(zona: 'porta', tipus: 'ratllada', foto: '/tmp/a.jpg')],
    );
    final progres = progresDe(vehicle);
    expect(progres.fets, {Pas.matricula, Pas.rodes, Pas.danys});
    expect(progres.actual, Pas.informe);
    expect(progresDe(vehicle, obert: Pas.danys).actual, Pas.danys);
  });
}
