// Nivell 3: la geometria de la moneda, amb monedes sintètiques de fondària coneguda.
// Mateixos casos que script/tests/test_moneda.py.

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/pantalles/moneda/controlador_moneda.dart';
import 'package:rodi_vision/profunditat/moneda.dart';

/// Punts de la vora visible i de la goma, com els marcaria una persona.
(List<Offset>, (Offset, Offset)) moneda(
  double diametreMm,
  double fondariaMm, {
  double pxPerMm = 30,
  double girGraus = 0,
  double sorollPx = 0,
}) {
  final aleatori = Random(7);
  final r = diametreMm / 2 * pxPerMm;
  const cx = 1000.0, cy = 900.0;
  final yGoma = cy + r - fondariaMm * pxPerMm;
  final a = girGraus * pi / 180;
  Offset gira(double x, double y) {
    final dx = x - cx, dy = y - cy;
    return Offset(
      cx + dx * cos(a) - dy * sin(a),
      cy + dx * sin(a) + dy * cos(a),
    );
  }

  double soroll() => (aleatori.nextDouble() * 2 - 1) * sorollPx;
  final limit = acos(max(-1.0, -(yGoma - cy) / r));
  final vora = [
    for (var i = 0; i < 7; i++)
      () {
        final t = -limit * 0.95 + i * limit * 1.9 / 6;
        return gira(cx + r * sin(t) + soroll(), cy - r * cos(t) + soroll());
      }(),
  ];
  return (vora, (gira(cx - 1.4 * r, yGoma), gira(cx + 1.4 * r, yGoma)));
}

void main() {
  group('sense soroll, el càlcul és exacte', () {
    for (final m in Moneda.values) {
      for (final fondaria in [0.0, 1.6, 3.0, 5.0, 8.0]) {
        for (final gir in [0.0, 25.0, -90.0, 180.0]) {
          test('${m.nom}, $fondaria mm, $gir°', () {
            final (vora, goma) = moneda(m.diametreMm, fondaria, girGraus: gir);
            final mesura = mesuraMoneda(vora, goma, m.diametreMm)!;
            expect(mesura.profunditatMm, closeTo(fondaria, 1e-6));
          });
        }
      }
    }
  });

  test('punts desviats dos píxels donen menys d\'una desena', () {
    for (final fondaria in [1.6, 3.0, 5.0, 8.0]) {
      final (vora, goma) = moneda(23.25, fondaria, sorollPx: 2);
      final mesura = mesuraMoneda(vora, goma, 23.25)!;
      expect((mesura.profunditatMm - fondaria).abs(), lessThan(0.1));
    }
  });

  test('calen tres punts', () {
    expect(ajustaCercle(const [Offset.zero, Offset(1, 1)]), isNull);
  });

  group('controlador', () {
    test('vora, goma i resultat', () {
      final c = ControladorMoneda();
      final (vora, goma) = moneda(23.25, 4.2);
      expect(c.potPassarAGoma, isFalse);
      vora.forEach(c.afegeix);
      c.passaAGoma();
      expect(c.fase, FaseMoneda.goma);
      c.afegeix(goma.$1);
      expect(c.mesura, isNull);
      c.afegeix(goma.$2);
      expect(c.mesura!.profunditatMm, closeTo(4.2, 1e-6));
      expect(c.valida, isTrue);
      expect(c.avisos, isEmpty);
    });

    test('canviar de moneda canvia l\'escala', () {
      final c = ControladorMoneda();
      final (vora, goma) = moneda(23.25, 4.2);
      vora.forEach(c.afegeix);
      c.passaAGoma();
      c
        ..afegeix(goma.$1)
        ..afegeix(goma.$2)
        ..canviaMoneda(Moneda.dosEuros);
      expect(c.mesura!.profunditatMm, closeTo(4.2 * 25.75 / 23.25, 1e-6));
    });

    test('desfer torna enrere pas a pas', () {
      final c = ControladorMoneda();
      final (vora, goma) = moneda(23.25, 4.2);
      vora.forEach(c.afegeix);
      c
        ..passaAGoma()
        ..afegeix(goma.$1)
        ..desfes();
      expect(c.goma, isEmpty);
      c.desfes();
      expect(c.fase, FaseMoneda.vora);
      c.desfes();
      expect(c.vora.length, vora.length - 1);
    });

    test('arrossegar punts de la vora i de la goma recalcula la fondària', () {
      final c = ControladorMoneda();
      final (vora, goma) = moneda(23.25, 4.2);
      vora.forEach(c.afegeix);
      c
        ..passaAGoma()
        ..afegeix(goma.$1)
        ..afegeix(goma.$2);
      expect(c.nansVora, vora);

      // Amb la goma 10 px més avall, la ranura és 10 px (1/3 de mm) menys fonda.
      c
        ..movaGoma(0, goma.$1 + const Offset(0, 10))
        ..movaGoma(1, goma.$2 + const Offset(0, 10));
      final moguda = 4.2 - 10 / 30;
      expect(c.mesura!.profunditatMm, closeTo(moguda, 1e-6));

      // Un punt de la vora fora de lloc canvia el cercle; tornar-lo, ho desfà.
      c.movaVora(2, vora[2] + const Offset(15, -9));
      expect(c.mesura!.profunditatMm, isNot(closeTo(moguda, 1e-3)));
      c.movaVora(2, vora[2]);
      expect(c.mesura!.profunditatMm, closeTo(moguda, 1e-6));
      expect(c.vora.length, vora.length);
    });

    test('un punt que no existeix no canvia res', () {
      final c = ControladorMoneda();
      final (vora, goma) = moneda(23.25, 4.2);
      vora.forEach(c.afegeix);
      c
        ..passaAGoma()
        ..afegeix(goma.$1)
        ..afegeix(goma.$2);
      final abans = c.mesura!.profunditatMm;
      c
        ..movaVora(99, const Offset(1, 1))
        ..movaVora(-1, const Offset(1, 1))
        ..movaGoma(2, const Offset(1, 1));
      expect(c.mesura!.profunditatMm, closeTo(abans, 1e-9));
    });

    test('avisa si la moneda surt petita', () {
      final c = ControladorMoneda();
      final (vora, goma) = moneda(23.25, 4.2, pxPerMm: 5);
      vora.forEach(c.afegeix);
      c
        ..passaAGoma()
        ..afegeix(goma.$1)
        ..afegeix(goma.$2);
      expect(c.avisos, contains(contains('petita')));
    });
  });
}
