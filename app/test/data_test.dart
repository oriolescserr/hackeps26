import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/core/data.dart';

void main() {
  test('la data s\'escriu amb el mes en lletres', () {
    expect(dataBonica(DateTime(2026, 11, 28)), '28 de novembre de 2026');
    expect(dataBonica(DateTime(2026, 4, 1)), "1 d'abril de 2026");
  });
}
