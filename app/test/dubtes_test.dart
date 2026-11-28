import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/flanc/dubtes.dart';

void main() {
  test('les lectures reals de la franja: només la llanta queda en dubte', () {
    // Tal com les ha llegit ML Kit al mòbil (205/55R16).
    expect(
      midesPossibles(['2D5/SSR1S', '2DS/SSR1S', '2D5/5SR1S', '2D5/S5RS']),
      {'205/55 R15', '205/55 R16'},
    );
  });

  test('sense lletres dubtoses, una sola mida', () {
    expect(midesPossibles(['205/55R16 94W']), {'205/55 R16'});
  });

  test('una sola lectura amb S a tot arreu obre totes les opcions vàlides', () {
    expect(midesPossibles(['2D5/SSR1S']), {
      '205/55 R15',
      '205/55 R16',
      '205/65 R15',
      '205/65 R16',
    });
  });

  test('text sense mida', () {
    expect(midesPossibles(['EfficientGrip']), isEmpty);
  });

  test('llanta il·legible: proposa les mides habituals amb 205/55', () {
    // Lectures reals de ML Kit en què la llanta no s'ha pogut llegir.
    final mides = midesPerAmpladaIPerfil([
      '2D5S5R5',
      '205/',
      '2D5/SSRS',
      '2125',
    ]);
    expect(mides, ['205/55 R16', '205/55 R17', '205/65 R15', '205/65 R16']);
  });

  test('un DOT sol no proposa cap mida', () {
    expect(midesPerAmpladaIPerfil(['2125', '1X1R2125']), isEmpty);
  });
}
