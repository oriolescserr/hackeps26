// La moneda es troba sola: monedes pintades sobre goma, de centre i radi coneguts.

import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/pantalles/moneda/controlador_moneda.dart';
import 'package:rodi_vision/profunditat/detecta_moneda.dart';
import 'package:rodi_vision/profunditat/moneda.dart';

const ample = 900, alt = 1200;
const goma = (70, 70, 72), or = (150, 125, 70), plata = (130, 130, 132);
const pell = (200, 145, 130);

Uint8List foto((int, int, int) Function(int x, int y) color) {
  final rgba = Uint8List(ample * alt * 4);
  for (var y = 0; y < alt; y++) {
    for (var x = 0; x < ample; x++) {
      final (r, g, b) = color(x, y);
      rgba.setAll((y * ample + x) * 4, [r, g, b, 255]);
    }
  }
  return rgba;
}

/// Moneda d'1 € amb un dit que en tapa la part de dalt.
Uint8List ambMoneda(Offset centre, double radi) => foto((x, y) {
  final d = (Offset(x.toDouble(), y.toDouble()) - centre).distance;
  if (y < centre.dy - 0.5 * radi && (x - centre.dx).abs() < radi) return pell;
  if (d > radi) return goma;
  return d > 0.7 * radi ? or : plata;
});

void main() {
  for (final (centre, radi) in [
    (const Offset(450, 600), 200.0),
    (const Offset(300, 800), 140.0),
    (const Offset(600, 450), 280.0),
  ]) {
    test('troba la moneda de radi $radi a $centre', () {
      final punts = detectaMoneda(ambMoneda(centre, radi), ample, alt);
      final cercle = ajustaCercle(punts)!;
      expect((cercle.centre - centre).distance, lessThan(0.03 * radi));
      expect(cercle.radi, closeTo(radi, 0.02 * radi));
    });
  }

  test('sense moneda no proposa res', () {
    expect(detectaMoneda(foto((_, _) => goma), ample, alt), isEmpty);
    expect(
      detectaMoneda(foto((_, y) => y < alt ~/ 3 ? pell : goma), ample, alt),
      isEmpty,
    );
  });

  group('al controlador', () {
    final vora = [
      for (var i = 0; i < 8; i++)
        Offset(500 + 200 * cos(i * pi / 4), 500 + 200 * sin(i * pi / 4)),
    ];

    test('la vora trobada encercla la moneda i passa a la goma', () {
      final c = ControladorMoneda()..proposaVora(vora);
      expect(c.cercle!.radi, closeTo(200, 1e-6));
      expect(c.fase, FaseMoneda.goma);
    });

    test('no trepitja el que ja s\'ha marcat a mà', () {
      final c = ControladorMoneda()
        ..afegeix(const Offset(1, 2))
        ..proposaVora(vora);
      expect(c.vora, [const Offset(1, 2)]);
      expect(c.fase, FaseMoneda.vora);
    });
  });
}
