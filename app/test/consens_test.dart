import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/contracte/model.dart';
import 'package:rodi_vision/flanc/consens.dart';
import 'package:rodi_vision/flanc/regles.dart';

final _avui = DateTime(2026, 11, 28);

/// Una foto amb diverses versions, cada una amb el seu text.
List<DadesFlanc> foto(List<String> versions) => [
  for (final text in versions) llegeixText(text, avui: _avui),
];

void main() {
  test('guanya el valor que surt a més fotos', () {
    final c = combina([
      foto(['205/55 R16 91V']),
      foto(['205/55 R16 91V']),
      foto(['207/55 R16 94V', '265/55 R16 91V']),
    ]);
    expect(c.dades.mida.toString(), '205/55 R16');
    expect(c.vots['mida'], 2);
    expect(c.dades.carrega?.index, 91);
    expect(c.vots['carrega'], 3);
    expect(c.fotos, 3);
  });

  test(
    'una foto vota un cop encara que totes les versions llegeixin el mateix',
    () {
      final c = combina([
        foto(['195/65 R15 91H', '195/65 R15 91H', '195/65 R15 91H']),
        foto(['205/55 R16 91V']),
        foto(['205/55 R16 91V']),
      ]);
      expect(c.dades.mida.toString(), '205/55 R16');
    },
  );

  test('cada camp pot venir d\'una foto diferent', () {
    final c = combina([
      foto(['205/55 R16 91V']),
      foto(['DOT 4B2X 3HT 3423']),
      foto(['MICHELIN']),
    ]);
    expect(c.dades.textCanonic, 'Michelin 205/55 R16 91V DOT 3423');
    expect(c.dades.avisos, isEmpty);
  });

  test('sense lectures no inventa res', () {
    final c = combina([
      foto(['', 'soroll']),
    ]);
    expect(c.vots, isEmpty);
    expect(c.dades.mida, isNull);
    expect(c.dades.avisos, hasLength(2));
  });
}
