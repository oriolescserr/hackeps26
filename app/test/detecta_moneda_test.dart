// La moneda es troba sola: monedes pintades sobre goma, també inclinades.

import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/pantalles/moneda/controlador_moneda.dart';
import 'package:rodi_vision/profunditat/detecta_goma.dart';
import 'package:rodi_vision/profunditat/detecta_moneda.dart';
import 'package:rodi_vision/profunditat/ellipse.dart';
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

/// Quant lluny del centre és un punt, en radis de la moneda (1 és la vora).
double radis(Ellipse e, double x, double y) =>
    (e.redreca(Offset(x, y)) - e.centre).distance / e.semiMajor;

/// Moneda d'1 € amb un dit que en tapa la part de dalt.
Uint8List ambMoneda(Ellipse e) => foto((x, y) {
  final d = radis(e, x.toDouble(), y.toDouble());
  if (y < e.centre.dy - 0.6 * e.semiMajor &&
      (x - e.centre.dx).abs() < e.semiMajor) {
    return pell;
  }
  if (d > 1) return goma;
  return d > 1 / 1.41 ? or : plata;
});

void main() {
  for (final e in const [
    Ellipse(Offset(450, 600), 200, 200, 0),
    Ellipse(Offset(400, 700), 220, 155, pi / 2),
    Ellipse(Offset(500, 500), 240, 170, 1.2),
  ]) {
    test('troba la moneda amb proporció ${e.proporcio.toStringAsFixed(2)}', () {
      final trobada = detectaMoneda(ambMoneda(e), ample, alt)!;
      expect(
        (trobada.centre - e.centre).distance,
        lessThan(0.03 * e.semiMajor),
      );
      expect(trobada.semiMajor, closeTo(e.semiMajor, 0.03 * e.semiMajor));
      expect(trobada.proporcio, closeTo(e.proporcio, 0.04));
    });
  }

  test('sense moneda no proposa res', () {
    const e = Ellipse(Offset(450, 600), 200, 200, 0);
    expect(detectaMoneda(foto((_, _) => goma), ample, alt), isNull);
    // Una rodona daurada sense anell no és la moneda.
    final disc = foto((x, y) => radis(e, x * 1.0, y * 1.0) > 1 ? goma : or);
    expect(detectaMoneda(disc, ample, alt), isNull);
    final dit = foto((_, y) => y < alt ~/ 3 ? pell : goma);
    expect(detectaMoneda(dit, ample, alt), isNull);
  });

  test('inclinada, la fondària és la mateixa que de cara', () {
    // Moneda de radi 300 px amb la goma 90 px per sobre del punt de baix.
    const e = Ellipse(Offset(1000, 900), 300, 195, 0.4);
    Offset inclina(Offset p) {
      final d = p - e.centre;
      final u = d.dx * cos(e.angle) + d.dy * sin(e.angle);
      final v = (-d.dx * sin(e.angle) + d.dy * cos(e.angle)) * e.proporcio;
      return e.centre +
          Offset(
            u * cos(e.angle) - v * sin(e.angle),
            u * sin(e.angle) + v * cos(e.angle),
          );
    }

    final mesura = mesuraInclinada(e, (
      inclina(const Offset(600, 1110)),
      inclina(const Offset(1400, 1110)),
    ), 23.25)!;
    expect(mesura.profunditatMm, closeTo(90 * 23.25 / 600, 1e-6));
  });

  group('la línia de la goma', () {
    const e = Ellipse(Offset(450, 600), 200, 200, 0);

    /// Moneda i, a cada costat, ratlles fosques a les alçades [ratlles].
    Uint8List ambRatlles(List<int> ratlles) => foto((x, y) {
      final d = radis(e, x * 1.0, y * 1.0);
      if (d <= 1) return d > 1 / 1.41 ? or : plata;
      return ratlles.any((r) => (y - r).abs() <= 7) ? (15, 15, 16) : goma;
    });

    test('agafa la més alta de les ratlles fosques', () {
      final (a, b) = detectaGoma(ambRatlles([720, 770]), ample, alt, e)!;
      expect(a.dy, closeTo(720, 8));
      expect(b.dy, closeTo(720, 8));
      expect(a.dx, lessThan(e.centre.dx));
      expect(b.dx, greaterThan(e.centre.dx));
    });

    test('sense cap ratlla no proposa res', () {
      expect(detectaGoma(ambRatlles(const []), ample, alt, e), isNull);
    });

    test('una ratlla per sobre de la meitat de la moneda no compta', () {
      expect(detectaGoma(ambRatlles([520]), ample, alt, e), isNull);
    });
  });

  group('al controlador', () {
    const vora = Ellipse(Offset(500, 500), 200, 150, 0.3);

    test('la vora trobada passa directament a la goma', () {
      final c = ControladorMoneda()..proposa(vora, null);
      expect(c.ellipse, vora);
      expect(c.fase, FaseMoneda.goma);
      c
        ..afegeix(const Offset(300, 600))
        ..afegeix(const Offset(700, 600));
      expect(c.mesura, isNotNull);
    });

    test('amb la goma trobada ja hi ha mesura, i es pot desfer', () {
      final c = ControladorMoneda()
        ..proposa(vora, (const Offset(300, 600), const Offset(700, 600)));
      expect(c.mesura, isNotNull);
      c
        ..desfes()
        ..desfes();
      expect(c.goma, isEmpty);
      expect(c.ellipse, vora);
    });

    test('desfer o tornar a començar permet marcar a mà', () {
      final c = ControladorMoneda()
        ..proposa(vora, null)
        ..desfes();
      expect(c.buit, isTrue);
      expect(c.fase, FaseMoneda.vora);
      c
        ..proposa(vora, null)
        ..reinicia();
      expect(c.ellipse, isNull);
    });

    test('els punts de la vora trobada es poden arrossegar', () {
      final c = ControladorMoneda()..proposa(vora, null);
      expect(c.nansVora.length, ControladorMoneda.puntsEditables);
      final p = c.nansVora[0];
      c.movaVora(0, p + const Offset(25, 0));
      expect(c.nansVora[0], p + const Offset(25, 0));
      expect(c.ellipse, isNotNull);
      expect((c.ellipse!.centre - vora.centre).distance, greaterThan(0));
    });

    test('desfer la vora trobada en treu també els punts', () {
      final c = ControladorMoneda()
        ..proposa(vora, null)
        ..desfes();
      expect(c.nansVora, isEmpty);
    });

    test('desfer un arrossegament torna la goma on era, sense treure-la', () {
      const a = Offset(300, 600), b = Offset(700, 600);
      final c = ControladorMoneda()..proposa(vora, (a, b));
      c
        ..movaGoma(0, const Offset(310, 620))
        ..movaGoma(0, const Offset(320, 640))
        ..acabaArrossegament()
        ..movaGoma(1, const Offset(710, 650))
        ..acabaArrossegament()
        ..desfes();
      expect(c.goma, [const Offset(320, 640), b]);
      c.desfes();
      expect(c.goma, [a, b]);
    });

    test('desfer un arrossegament de la vora recupera la vora trobada', () {
      final c = ControladorMoneda()..proposa(vora, null);
      final nans = c.nansVora;
      c
        ..movaVora(0, nans[0] + const Offset(25, 0))
        ..acabaArrossegament()
        ..desfes();
      expect(c.nansVora, nans);
      expect(c.ellipse, vora);
    });

    test('agafar un punt sense moure\'l no compta com a pas', () {
      const a = Offset(300, 600), b = Offset(700, 600);
      final c = ControladorMoneda()..proposa(vora, (a, b));
      c
        ..movaGoma(0, const Offset(310, 620))
        ..acabaArrossegament()
        ..movaGoma(0, const Offset(310, 620))
        ..acabaArrossegament()
        ..desfes();
      expect(c.goma, [a, b]);
    });

    test('no trepitja el que ja s\'ha marcat a mà', () {
      final c = ControladorMoneda()
        ..afegeix(const Offset(1, 2))
        ..proposa(vora, null);
      expect(c.vora, [const Offset(1, 2)]);
      expect(c.ellipse, isNull);
    });
  });
}
