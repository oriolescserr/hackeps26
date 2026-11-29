// La moneda clara sobre goma negra: el detector troba el cercle i la línia de la
// goma, i la geometria de moneda.dart en treu la fondària.

import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/pantalles/moneda/controlador_moneda.dart';
import 'package:rodi_vision/profunditat/detecta_cercle.dart';
import 'package:rodi_vision/profunditat/moneda.dart';

const ample = 1000, alt = 1200;

/// Foto negra (goma) amb una moneda clara de radi [r] px centrada a [centre], i la
/// goma que en tapa [fondariaMm] per sota. [girGraus] inclina la línia de la goma.
Uint8List fotoMoneda({
  required double fondariaMm,
  double r = 200,
  Offset centre = const Offset(500, 560),
  double girGraus = 0,
  double diametreMm = 23.25,
}) {
  final rgba = Uint8List(ample * alt * 4);
  final aleatori = Random(3);
  final a = girGraus * pi / 180;
  // La normal de la goma apunta cap amunt, cap a la part visible de la moneda.
  final n = Offset(sin(a), -cos(a));
  final alcada = r - fondariaMm * (2 * r) / diametreMm;
  for (var y = 0; y < alt; y++) {
    for (var x = 0; x < ample; x++) {
      final d = Offset(x.toDouble(), y.toDouble()) - centre;
      final dins = d.distance <= r;
      final visible = d.dx * n.dx + d.dy * n.dy > -alcada;
      // Una mica de gra a la goma i ombra a la moneda, com a les fotos.
      final soroll = aleatori.nextInt(12);
      final v = dins && visible
          ? 190 - (d.dy / r * 25).round() + soroll
          : 14 + soroll;
      rgba.setAll((y * ample + x) * 4, [v, v, v + 3, 255]);
    }
  }
  return rgba;
}

void main() {
  for (final (fondaria, gir) in [(3.0, 0.0), (1.6, 0.0), (6.0, 8.0)]) {
    test('troba la moneda i la goma: $fondaria mm, goma a $gir°', () {
      final proposta = detectaMonedaClara(
        fotoMoneda(fondariaMm: fondaria, girGraus: gir),
        ample,
        alt,
      );
      expect(proposta, isNotNull);
      final c = ControladorMoneda()..proposaPunts(proposta);
      expect(c.automatica, isTrue);
      expect(c.moneda, Moneda.unEuro);
      expect(c.mesura!.profunditatMm, closeTo(fondaria, 0.5));
      expect(c.superaControls, isTrue);
    });
  }

  test('canviar a 2 € recalcula la fondària trobada', () {
    final c = ControladorMoneda()
      ..proposaPunts(detectaMonedaClara(fotoMoneda(fondariaMm: 3), ample, alt));
    final unEuro = c.mesura!.profunditatMm;
    c.canviaMoneda(Moneda.dosEuros);
    expect(c.mesura!.profunditatMm, closeTo(unEuro * 25.75 / 23.25, 1e-9));
  });

  group('els punts trobats sols es poden arrossegar', () {
    ControladorMoneda trobada() => ControladorMoneda()
      ..proposaPunts(detectaMonedaClara(fotoMoneda(fondariaMm: 3), ample, alt));

    test('la vora ensenya una mostra de punts, no tots', () {
      final c = trobada();
      expect(c.automatica, isTrue);
      expect(c.nansVora.length, ControladorMoneda.puntsEditables);
      expect(c.vora.length, greaterThan(ControladorMoneda.puntsEditables));
    });

    test('moure un punt de la vora la deixa només amb la mostra', () {
      final c = trobada();
      final punts = c.nansVora;
      final nou = punts[0] + const Offset(40, 0);
      c.movaVora(0, nou);
      expect(c.automatica, isFalse);
      expect(c.vora.length, ControladorMoneda.puntsEditables);
      expect(c.nansVora[0], nou);
      expect(c.nansVora.sublist(1), punts.sublist(1));
      expect(c.mesura, isNotNull);
    });

    test('moure la goma no toca la vora', () {
      final c = trobada();
      final vora = c.vora;
      final abans = c.mesura!.profunditatMm;
      final goma = c.goma;
      c.movaGoma(1, goma[1] + const Offset(0, -20));
      expect(c.automatica, isFalse);
      expect(c.goma[1], goma[1] + const Offset(0, -20));
      expect(c.vora, vora);
      expect(c.mesura!.profunditatMm, isNot(closeTo(abans, 1e-6)));
    });

    test('tocar la foto no hi afegeix cap punt', () {
      final c = trobada();
      final vora = c.vora, goma = c.goma;
      c.afegeix(const Offset(10, 10));
      expect(c.automatica, isTrue);
      expect(c.vora, vora);
      expect(c.goma, goma);
    });

    test('desfer deixa la vora com a punts editables', () {
      final c = trobada()..desfes();
      expect(c.goma.length, 1);
      expect(c.vora.length, ControladorMoneda.puntsEditables);
      expect(c.nansVora, c.vora);
    });
  });

  test('una foto negra sense moneda no dona cap resultat', () {
    final negra = Uint8List(ample * alt * 4);
    final aleatori = Random(5);
    for (var i = 0; i < negra.length; i += 4) {
      final v = 12 + aleatori.nextInt(14);
      negra.setAll(i, [v, v, v, 255]);
    }
    final proposta = detectaMonedaClara(negra, ample, alt);
    expect(proposta, isNull);
    final c = ControladorMoneda()
      ..comencaCerca()
      ..proposaPunts(proposta);
    expect(c.automatica, isFalse);
    expect(c.mesura, isNull);
    expect(c.fase, FaseMoneda.vora);
    expect(c.buscant, isFalse);
  });

  test('una moneda massa petita no passa els controls i es marca a mà', () {
    final proposta = detectaMonedaClara(
      fotoMoneda(fondariaMm: 3, r: 110),
      ample,
      alt,
    );
    final c = ControladorMoneda()..proposaPunts(proposta);
    expect(c.automatica, isFalse);
    expect(c.buit, isTrue);
    expect(c.fase, FaseMoneda.vora);
  });

  test('un disc sencer, sense goma, no es dona per mesurat', () {
    final proposta = detectaMonedaClara(fotoMoneda(fondariaMm: -1), ample, alt);
    expect(proposta, isNull);
  });
}
