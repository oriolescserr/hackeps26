import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/contracte/model.dart';

import 'contracte.dart';

void main() {
  test("el model llegeix i torna a escriure igual l'exemple del contracte", () {
    final exemple = llegeixContracte('vehicle.exemple.json');
    expect(Vehicle.fromJson(exemple).toJson(), equals(exemple));
  });

  test('vehicle nou: id UUID i matrícula normalitzada', () {
    final v = Vehicle.nou('1234-klm ');
    expect(v.matricula, '1234KLM');
    expect(
      RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      ).hasMatch(v.id),
      isTrue,
    );
  });

  test('semàfor de Rodi', () {
    expect(estatDeProfunditat(1.2), Estat.illegal);
    expect(estatDeProfunditat(1.6), Estat.canviar);
    expect(estatDeProfunditat(3.0), Estat.planificar);
    expect(estatDeProfunditat(4.0), Estat.correcte);
    expect(estatDeProfunditat(null), Estat.senseDades);
  });

  test('profunditat mínima', () {
    expect(
      const Profunditat(interior: 4.8, centre: 2.1, exterior: 5).minima,
      2.1,
    );
    expect(const Profunditat().minima, isNull);
  });
}
