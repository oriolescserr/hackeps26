// Troba sola la moneda d'1 € a la foto, per no haver de marcar-ne la vora a mà.
//
// Compta amb dues coses: la moneda és sempre la mateixa (anell daurat, centre que no
// ho és) i al voltant hi ha goma fosca o grisa, sense color. Primer busca en petit la
// rodona que millor fa de plantilla i després afina la vora exterior de l'anell.
// La pell dels dits és més vermella que daurada i queda fora.

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show Offset;

import 'moneda.dart';

const _costatGros = 180;
const _costatFi = 600;
const _mostres = 48;
const _raigs = 96;
const _puntuacioMinima = 0.45;
const _puntsMinims = 10;
const _puntsMaxims = 24;

/// Més desajust que això no és una moneda: al flanc hi ha vores que fan corba.
const _desajustMaximMm = 0.4;

/// Quins píxels són daurats, en una còpia reduïda de la foto.
class _Mascara {
  _Mascara(Uint8List rgba, int ample, int alt, int costat)
    : factor = max(1.0, min(ample, alt) / costat) {
    w = (ample / factor).floor();
    h = (alt / factor).floor();
    bits = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      final y0 = (y * factor).floor(), y1 = min(alt, ((y + 1) * factor).ceil());
      for (var x = 0; x < w; x++) {
        final x0 = (x * factor).floor();
        final x1 = min(ample, ((x + 1) * factor).ceil());
        var r = 0, g = 0, b = 0;
        for (var j = y0; j < y1; j++) {
          for (var i = x0; i < x1; i++) {
            final p = (j * ample + i) * 4;
            r += rgba[p];
            g += rgba[p + 1];
            b += rgba[p + 2];
          }
        }
        final n = (y1 - y0) * (x1 - x0);
        if (_daurat(r / n, g / n, b / n)) bits[y * w + x] = 1;
      }
    }
  }

  /// Píxels de la foto per cada píxel de la màscara.
  final double factor;
  late final int w, h;
  late final Uint8List bits;

  static bool _daurat(double r, double g, double b) =>
      r > 35 && r - g > -2 && g - b > 6 && g - b >= 0.6 * (r - g);

  bool dins(int x, int y) => x >= 0 && y >= 0 && x < w && y < h;

  /// Fora de la foto compta com el píxel de la vora.
  int a(double x, double y) =>
      bits[y.round().clamp(0, h - 1) * w + x.round().clamp(0, w - 1)];
}

typedef _Rodona = ({double x, double y, double r, double punts});

final _cos = [for (var i = 0; i < _mostres; i++) cos(i * 2 * pi / _mostres)];
final _sin = [for (var i = 0; i < _mostres; i++) sin(i * 2 * pi / _mostres)];

/// Com de bé fa de moneda una rodona: daurat a l'anell, i ni al centre ni a fora.
double _puntua(_Mascara m, double x, double y, double r) {
  var nomesAnell = 0, anellIFora = 0, centre = 0;
  for (var i = 0; i < _mostres; i++) {
    final c = _cos[i], s = _sin[i];
    final anell = m.a(x + 0.86 * r * c, y + 0.86 * r * s);
    final fora = m.a(x + 1.2 * r * c, y + 1.2 * r * s);
    nomesAnell += anell & (1 - fora);
    anellIFora += anell & fora;
    centre += m.a(x + 0.35 * r * c, y + 0.35 * r * s);
  }
  return (nomesAnell - 0.7 * centre - 0.3 * anellIFora) / _mostres;
}

_Rodona _busca(_Mascara m) {
  final curt = min(m.w, m.h);
  final rMinim = 0.1 * curt, rMaxim = 0.42 * curt;
  _Rodona millor = (x: 0, y: 0, r: rMinim, punts: -double.infinity);
  void prova(double x, double y, double r) {
    final punts = _puntua(m, x, y, r);
    if (punts > millor.punts) millor = (x: x, y: y, r: r, punts: punts);
  }

  for (var r = rMinim; r <= rMaxim; r += 1.5) {
    final pas = max(2, r ~/ 8);
    for (var y = 0; y < m.h; y += pas) {
      for (var x = 0; x < m.w; x += pas) {
        prova(x.toDouble(), y.toDouble(), r);
      }
    }
  }
  for (final pas in [2.0, 1.0, 0.5]) {
    final base = millor;
    for (var i = -3; i <= 3; i++) {
      for (var j = -3; j <= 3; j++) {
        for (var k = -3; k <= 3; k++) {
          prova(
            base.x + i * pas,
            base.y + j * pas,
            max(rMinim, base.r + k * pas),
          );
        }
      }
    }
  }
  return millor;
}

/// Per cada raig des del centre, on s'acaba el daurat. Els raigs que no acaben net
/// (dit al davant, cantell de la moneda) no hi compten.
List<Offset> _voraExterior(_Mascara m, double x, double y, double r) {
  final punts = <Offset>[];
  for (var i = 0; i < _raigs; i++) {
    final t = i * 2 * pi / _raigs;
    final c = cos(t), s = sin(t);
    int? mira(double d) {
      final px = (x + d * c).round(), py = (y + d * s).round();
      return m.dins(px, py) ? m.bits[py * m.w + px] : null;
    }

    var d = 0.84 * r;
    if (mira(d) != 1) continue;
    while (d < 1.15 * r && mira(d + 0.5) == 1) {
      d += 0.5;
    }
    if (d >= 1.15 * r) continue;
    var daurats = 0, total = 0;
    for (var f = d + 0.5; f <= 1.15 * r; f += 0.5) {
      final v = mira(f);
      if (v == null) break;
      daurats += v;
      total++;
    }
    if (total == 0 || daurats > 0.15 * total) continue;
    punts.add(Offset(x + (d + 0.25) * c, y + (d + 0.25) * s));
  }
  return punts;
}

/// Treu els punts que s'aparten del cercle que fan els altres.
List<Offset> _neteja(List<Offset> punts) {
  var nets = punts;
  for (var volta = 0; volta < 4; volta++) {
    final cercle = ajustaCercle(nets);
    if (cercle == null) break;
    double error(Offset p) =>
        ((p - cercle.centre).distance - cercle.radi).abs();
    final errors = nets.map(error).toList()..sort();
    final llindar = max(1.0, 2.5 * errors[errors.length ~/ 2]);
    nets = [
      for (final p in nets)
        if (error(p) < llindar) p,
    ];
  }
  return nets;
}

/// Punts de la vora visible de la moneda, en píxels de la foto. Buida si no n'hi ha
/// cap de clara. [rgba] són els píxels de la foto ja ben orientada.
List<Offset> detectaMoneda(Uint8List rgba, int ample, int alt) {
  final gros = _Mascara(rgba, ample, alt, _costatGros);
  final rodona = _busca(gros);
  if (rodona.punts < _puntuacioMinima) return const [];

  final fi = _Mascara(rgba, ample, alt, _costatFi);
  final k = gros.factor / fi.factor;
  final punts = _neteja(
    _voraExterior(fi, rodona.x * k, rodona.y * k, rodona.r * k),
  );
  if (punts.length < _puntsMinims) return const [];
  final cercle = ajustaCercle(punts);
  if (cercle == null) return const [];
  final mmPerPx = Moneda.unEuro.diametreMm / (2 * cercle.radi);
  if (cercle.errorRmsPx * mmPerPx > _desajustMaximMm) return const [];

  // Pocs punts i repartits: el cercle surt igual i es poden desfer a mà.
  final quants = min(punts.length, _puntsMaxims);
  return [
    for (var i = 0; i < quants; i++)
      punts[i * punts.length ~/ quants] * fi.factor,
  ];
}
