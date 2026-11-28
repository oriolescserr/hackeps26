import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/pantalles/linies/controlador_linies.dart';

void main() {
  test(
    'tres punts fan un arc; afegir la línia deixa la foto neta per a una altra',
    () {
      final c = ControladorLinies();
      expect(c.arc, isNull);
      c
        ..afegeixPunt((x: 100, y: 300))
        ..afegeixPunt((x: 300, y: 250))
        ..afegeixPunt((x: 500, y: 300))
        ..afegeixPunt((x: 900, y: 900)); // el quart no compta
      expect(c.punts, hasLength(3));
      expect(c.arc, isNotNull);
      expect(
        c.migAlt,
        closeTo(c.arc!.longitud * ControladorLinies.alcadaPerDefecte, 1e-9),
      );

      c.guardaFranja('franja1.jpg');
      expect(c.franges, ['franja1.jpg']);
      expect(c.punts, isEmpty);
      expect(c.arc, isNull);
    },
  );

  test('desfer treu l\'últim punt', () {
    final c = ControladorLinies()
      ..afegeixPunt((x: 1, y: 1))
      ..afegeixPunt((x: 2, y: 2))
      ..desfes();
    expect(c.punts, [(x: 1.0, y: 1.0)]);
  });
}
