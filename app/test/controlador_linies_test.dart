import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/pantalles/linies/controlador_linies.dart';

void main() {
  test('en deixar anar el dit, el traç és la línia que es llegeix', () {
    final c = ControladorLinies()..comenca((x: 100, y: 300));
    for (var x = 150.0; x <= 500; x += 50) {
      c.mou((x: x, y: 300));
    }
    expect(c.trac, hasLength(9));
    expect(c.arc, isNull);
    expect(c.acaba(1000), isNotNull);
    expect(c.arc, isNotNull);
    expect(c.trac, isEmpty);

    c.comenca((x: 10, y: 10)); // un traç nou esborra l'anterior
    expect(c.arc, isNull);
  });

  test('un toc o un traç massa curt no compta', () {
    final c = ControladorLinies()..comenca((x: 1, y: 1));
    expect(c.acaba(1000), isNull);
    c
      ..comenca((x: 1, y: 1))
      ..mou((x: 30, y: 1));
    expect(c.acaba(1000), isNull);
  });

  test('el gruix es canvia dins dels límits i esborra la línia pintada', () {
    final c = ControladorLinies()
      ..comenca((x: 0, y: 0))
      ..mou((x: 500, y: 0))
      ..acaba(1000);
    expect(c.gruix, ControladorLinies.gruixPerDefecte);
    c.canviaGruix(.15);
    expect(c.gruix, .15);
    expect(c.arc, isNull);
    expect(c.ajustant, isTrue);
    c.acabaGruix();
    expect(c.ajustant, isFalse);
    c.canviaGruix(9);
    expect(c.gruix, ControladorLinies.gruixMaxim);
  });
}
