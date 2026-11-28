import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rodi_vision/flanc/desenrotlla.dart';

const _c = (x: 500.0, y: 500.0);

/// Anells concèntrics: el gris val la distància al centre menys 200. A l'esquerra
/// de l'eix vertical hi ha una marca negra per saber cap on es llegeix.
img.Image anells() {
  final foto = img.Image(width: 1000, height: 1000);
  for (var y = 0; y < 1000; y++) {
    for (var x = 0; x < 1000; x++) {
      final d = sqrt(pow(x - _c.x, 2) + pow(y - _c.y, 2));
      final marca = x < 300 && y < 400 && (d - 300).abs() < 5;
      final v = marca ? 0 : (d - 200).clamp(0, 255).round();
      foto.setPixelRgb(x, y, v, v, v);
    }
  }
  return foto;
}

Punt sobreCercle(double graus, [double r = 300]) =>
    (x: _c.x + r * cos(graus * pi / 180), y: _c.y + r * sin(graus * pi / 180));

void main() {
  final foto = anells();
  // Text a dalt del pneumàtic: d'esquerra (-140°) a dreta (-40°).
  final a = sobreCercle(-140), b = sobreCercle(-90), c = sobreCercle(-40);

  test("l'arc redreçat dona files de gris constant: cada fila és un radi", () {
    final franja = desenrotlla(foto, Arc(a, b, c), migAlt: 40, escala: 1);
    for (final y in [0, franja.height ~/ 2, franja.height - 1]) {
      final valors = [
        for (var x = franja.width ~/ 3; x < franja.width; x += 20)
          franja.getPixel(x, y).r.toInt(),
      ];
      expect(
        valors.reduce(max) - valors.reduce(min),
        lessThanOrEqualTo(2),
        reason: 'fila $y',
      );
    }
    // Dalt de la franja = més lluny del centre (dalt de les lletres).
    expect(franja.getPixel(franja.width ~/ 2, 0).r, closeTo(140, 3));
    expect(
      franja.getPixel(franja.width ~/ 2, franja.height - 1).r,
      closeTo(60, 3),
    );
  });

  test(
    'es llegeix en sentit horari encara que els punts es marquin al revés',
    () {
      for (final arc in [Arc(a, b, c), Arc(c, b, a)]) {
        final franja = desenrotlla(foto, arc, migAlt: 40, escala: 1);
        final mig = franja.height ~/ 2;
        expect(
          franja.getPixel(2, mig).r,
          lessThan(30),
          reason: 'la marca és a l\'inici',
        );
        expect(franja.getPixel(franja.width - 3, mig).r, closeTo(100, 3));
      }
    },
  );

  test('la longitud és la de l\'arc', () {
    expect(Arc(a, b, c).longitud, closeTo(300 * 100 * pi / 180, 1));
  });

  test('tres punts alineats fan una recta', () {
    final arc = Arc((x: 100, y: 200), (x: 300, y: 200), (x: 500, y: 200));
    expect(arc.longitud, closeTo(400, 1e-6));
    final dalt = arc.punt(0.5, 10);
    expect(dalt.x, closeTo(300, 1e-6));
    expect(dalt.y, closeTo(190, 1e-6));
  });

  test(
    "el dit que tremola segueix l'arc, una mica més llarg pels dos costats",
    () {
      final atzar = Random(3);
      for (final (g0, g1) in [(-140, -40), (170, 230), (-40, -140)]) {
        final pas = (g1 - g0) / 40;
        final arc = Arc.trac([
          for (var i = 0; i <= 40; i++)
            sobreCercle(g0 + pas * i, 300 + 8 * (atzar.nextDouble() - .5)),
        ])!;
        for (final t in [0.0, .25, .5, .75, 1.0]) {
          final p = arc.punt(t, 0);
          final r = sqrt(pow(p.x - _c.x, 2) + pow(p.y - _c.y, 2));
          expect(r, closeTo(300, 12), reason: '$g0..$g1 t=$t');
        }
        final llarg = 300 * (g1 - g0).abs() * pi / 180;
        expect(arc.longitud, greaterThan(llarg));
        expect(arc.longitud, lessThan(llarg * 1.35));
      }
    },
  );

  test('un traç recte dona una línia recta, i un de curt no val', () {
    final arc = Arc.trac([
      for (var x = 0.0; x <= 400; x += 20) (x: 100 + x, y: 200),
    ])!;
    expect(arc.punt(.5, 0).y, closeTo(200, 1e-6));
    expect(arc.punt(.5, 10).y, closeTo(190, 1e-6)); // cap amunt
    expect(Arc.trac([(x: 0, y: 0), (x: 5, y: 0)], llargadaMinima: 20), isNull);
  });
}
