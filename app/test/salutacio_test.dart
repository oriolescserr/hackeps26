import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/core/salutacio.dart';

void main() {
  test('bon dia abans de les 14, bona tarda a partir de les 14', () {
    expect(salutacio(DateTime(2026, 11, 28, 9)), 'Bon dia');
    expect(salutacio(DateTime(2026, 11, 28, 13, 59)), 'Bon dia');
    expect(salutacio(DateTime(2026, 11, 28, 14)), 'Bona tarda');
    expect(salutacio(DateTime(2026, 11, 28, 20)), 'Bona tarda');
  });
}
