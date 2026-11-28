// Nivell 4.
import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/contracte/model.dart';
import 'package:rodi_vision/informe/regles.dart';

/// Un vehicle amb (interior, centre, exterior) a cada roda donada.
Vehicle vehicle(Map<Posicio, (double, double, double)> rodes) => Vehicle(
  id: '6f1c2a9e-3b4d-4c8e-9a1f-2d3e4f5a6b7c',
  matricula: '1234KLM',
  pneumatics: {
    for (final MapEntry(:key, value: (i, c, e)) in rodes.entries)
      key: Pneumatic(
        profunditatMm: Profunditat(interior: i, centre: c, exterior: e),
      ),
  },
);

void main() {
  test('semàfor de Rodi', () {
    expect(estatDeProfunditat(1.2), Estat.illegal);
    expect(estatDeProfunditat(1.6), Estat.canviar);
    expect(estatDeProfunditat(2.2), Estat.canviar);
    expect(estatDeProfunditat(3.0), Estat.planificar);
    expect(estatDeProfunditat(4.0), Estat.correcte);
    expect(estatDeProfunditat(null), Estat.senseDades);
  });

  test('es mira la zona més gastada', () {
    final informe = generaInforme(vehicle({Posicio.de: (5, 5, 1.4)}));
    expect(informe.pneumatics[Posicio.de]!.profunditatMinimaMm, 1.4);
    expect(informe.pneumatics[Posicio.de]!.estat, Estat.illegal);
  });

  test('exemple de Rodi: canviar l\'eix posterior', () {
    final informe = generaInforme(
      vehicle({
        Posicio.de: (4.8, 4.8, 4.8),
        Posicio.dd: (4.5, 4.5, 4.5),
        Posicio.pe: (2.7, 2.7, 2.7),
        Posicio.pd: (2.9, 2.9, 2.9),
      }),
    );
    expect(informe.estatGeneral, Estat.canviar);
    expect(informe.recomanacions, [
      'Eix posterior: canviar els dos pneumàtics.',
    ]);
  });

  test('desgast desigual demana alineació', () {
    final informe = generaInforme(vehicle({Posicio.de: (3.5, 5, 5.2)}));
    expect(
      informe.recomanacions,
      contains("Eix davanter: revisar l'alineació."),
    );
  });

  test('centre gastat vol dir pressió alta', () {
    final informe = generaInforme(vehicle({Posicio.de: (6, 4.5, 6)}));
    expect(
      informe.pneumatics[Posicio.de]!.avisos,
      contains(contains('pressió massa alta')),
    );
    expect(
      informe.recomanacions,
      contains('Revisar la pressió dels pneumàtics.'),
    );
  });

  test('tot correcte', () {
    final informe = generaInforme(
      vehicle({for (final p in Posicio.values) p: (6, 6, 6)}),
    );
    expect(informe.recomanacions, ['Tots els pneumàtics estan en bon estat.']);
    expect(informe.falten, isEmpty);
  });

  test('diu quines rodes falten', () {
    final informe = generaInforme(vehicle({Posicio.de: (6, 6, 6)}));
    expect(informe.falten, [Posicio.dd, Posicio.pe, Posicio.pd]);
  });
}
