// Troba sola la moneda d'1 € a la foto, també si està inclinada.
//
// La goma i la plata no tenen color; l'anell de fora és daurat. Les dues vores
// d'aquest anell han de ser el mateix oval a dues mides, amb una proporció fixa.
// Si no hi ha dos arcs nets que ho compleixin, no es proposa res: val més marcar a
// mà que mesurar amb una moneda mal trobada.

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show Offset;

import 'ellipse.dart';

/// Cada passada: costat curt de la còpia reduïda i contrast mínim d'una vora. La
/// mateixa foto tornada a comprimir canvia prou perquè una sola passada falli.
const _passades = [(450, 2.0), (360, 2.0), (450, 1.2), (300, 1.2), (540, 2.0)];
const _sectors = 72;

/// Passades que han de repetir el mateix oval perquè es doni per bo.
const _coincidenciesMinimes = 2;

/// Com de daurat ha de ser l'anell, i quant més que el centre.
const _orMinim = 14.0, _orSobreCentre = 4.0;

/// Radi de fora dividit pel de dins de l'anell, amb marge.
const _anellMinim = 1.33, _anellMaxim = 1.48;

/// Un píxel de vora i la direcció cap on la foto es torna més daurada.
class _Vora {
  const _Vora(this.x, this.y, this.ux, this.uy);
  final int x, y;
  final double ux, uy;
  Offset get punt => Offset(x.toDouble(), y.toDouble());
}

/// Com de daurat és cada píxel, en una còpia reduïda i una mica suavitzada.
(Float32List, int, int) _daurat(Uint8List rgba, int ample, int alt, double k) {
  final w = (ample / k).floor(), h = (alt / k).floor();
  final d = Float32List(w * h);
  for (var y = 0; y < h; y++) {
    final y0 = (y * k).floor(), y1 = min(alt, ((y + 1) * k).ceil());
    for (var x = 0; x < w; x++) {
      final x0 = (x * k).floor(), x1 = min(ample, ((x + 1) * k).ceil());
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
      d[y * w + x] = (r - b) / n / ((r + g + b) / n + 60) * 400;
    }
  }
  const nucli = [1, 4, 6, 4, 1];
  var font = d;
  for (final (dx, dy) in [(1, 0), (0, 1)]) {
    final sortida = Float32List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var s = 0.0;
        for (var i = 0; i < 5; i++) {
          final xx = (x + (i - 2) * dx).clamp(0, w - 1);
          final yy = (y + (i - 2) * dy).clamp(0, h - 1);
          s += nucli[i] * font[yy * w + xx];
        }
        sortida[y * w + x] = s / 16;
      }
    }
    font = sortida;
  }
  return (font, w, h);
}

/// Vores primes (un píxel) agrupades en traços seguits. Els traços curts són gra
/// de la goma i es llencen.
List<List<_Vora>> _tracos(Float32List d, int w, int h, double contrast) {
  final gx = Float32List(w * h),
      gy = Float32List(w * h),
      m = Float32List(w * h);
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = y * w + x;
      gx[i] =
          (d[i - w + 1] +
              2 * d[i + 1] +
              d[i + w + 1] -
              d[i - w - 1] -
              2 * d[i - 1] -
              d[i + w - 1]) /
          8;
      gy[i] =
          (d[i + w - 1] +
              2 * d[i + w] +
              d[i + w + 1] -
              d[i - w - 1] -
              2 * d[i - w] -
              d[i - w + 1]) /
          8;
      m[i] = sqrt(gx[i] * gx[i] + gy[i] * gy[i]);
    }
  }
  final vores = <int, _Vora>{};
  for (var y = 3; y < h - 3; y++) {
    for (var x = 3; x < w - 3; x++) {
      final i = y * w + x;
      if (m[i] <= contrast) continue;
      final ux = gx[i] / m[i], uy = gy[i] / m[i];
      final davant = m[(y + uy).round() * w + (x + ux).round()];
      final darrere = m[(y - uy).round() * w + (x - ux).round()];
      if (m[i] >= davant && m[i] > darrere) vores[i] = _Vora(x, y, ux, uy);
    }
  }
  final tracos = <List<_Vora>>[];
  final vistes = <int>{};
  for (final inici in vores.keys) {
    if (!vistes.add(inici)) continue;
    final traco = <_Vora>[];
    final pendents = [inici];
    while (pendents.isNotEmpty) {
      final i = pendents.removeLast();
      final v = vores[i]!;
      traco.add(v);
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          final j = i + dy * w + dx;
          final veina = vores[j];
          if (veina != null &&
              v.ux * veina.ux + v.uy * veina.uy > 0.85 &&
              vistes.add(j)) {
            pendents.add(j);
          }
        }
      }
    }
    final xs = traco.map((v) => v.x), ys = traco.map((v) => v.y);
    if (max(xs.reduce(max) - xs.reduce(min), ys.reduce(max) - ys.reduce(min)) >=
        14) {
      tracos.add(traco);
    }
  }
  return tracos;
}

typedef _Suport = ({List<Offset> punts, double cobertura});

/// Les vores que ressegueixen l'el·lipse amb el daurat al costat que toca:
/// [sentit] 1 si és cap enfora (vora de dins), -1 si és cap endins (la de fora).
_Suport _suport(List<_Vora> vores, Ellipse e, double tolerancia, int sentit) {
  final c = cos(e.angle), s = sin(e.angle);
  final a2 = e.semiMajor * e.semiMajor, b2 = e.semiMenor * e.semiMenor;
  final abast = e.semiMajor + tolerancia;
  final punts = <Offset>[];
  final sectors = <int>{};
  for (final v in vores) {
    final dx = v.x - e.centre.dx, dy = v.y - e.centre.dy;
    if (dx.abs() > abast || dy.abs() > abast) continue;
    final p = dx * c + dy * s, q = -dx * s + dy * c;
    final f = p * p / a2 + q * q / b2 - 1;
    final gp = 2 * p / a2, gq = 2 * q / b2;
    final g = sqrt(gp * gp + gq * gq) + 1e-12;
    if (f.abs() / g >= tolerancia) continue;
    final nx = (gp * c - gq * s) / g, ny = (gp * s + gq * c) / g;
    if (sentit * (nx * v.ux + ny * v.uy) <= 0.93) continue;
    punts.add(v.punt);
    final t = atan2(q / e.semiMenor, p / e.semiMajor);
    sectors.add(((t + pi) / (2 * pi) * _sectors).floor() % _sectors);
  }
  return (punts: punts, cobertura: sectors.length / _sectors);
}

/// La vora de dins d'una moneda que es veu prou gran per mesurar-hi.
bool _mida(Ellipse e, int curt) =>
    e.semiMajor > 0.085 * curt &&
    e.semiMajor < 0.31 * curt &&
    e.proporcio > 0.5;

/// L'anell entre les dues vores ha de ser daurat: el forat d'un pneumàtic també
/// fa dos ovals, però entre ells hi ha goma.
bool _anellDaurat(Float32List d, int w, int h, Ellipse dins, double anell) {
  double mitjana(double k) {
    final valors = <double>[];
    for (var i = 0; i < _sectors; i++) {
      final p =
          dins.centre + (dins.punt(i * 2 * pi / _sectors) - dins.centre) * k;
      final x = p.dx.round(), y = p.dy.round();
      if (x >= 0 && y >= 0 && x < w && y < h) valors.add(d[y * w + x]);
    }
    if (valors.isEmpty) return 0;
    // La mediana: el dit tapa part de l'anell.
    valors.sort();
    return valors[valors.length ~/ 2];
  }

  final or = mitjana((1 + anell) / 2);
  return or >= _orMinim && or - mitjana(0.8) >= _orSobreCentre;
}

/// Parteix d'un traç que podria ser la vora de dins, hi busca la de fora i les
/// ajusta juntes. Torna la de dins, la de fora i quant se'n veu de totes dues.
(Ellipse, Ellipse, double)? _prova(
  List<_Vora> vores,
  List<Offset> llavor,
  int curt,
) {
  var dins = ajustaEllipses([llavor])?.single;
  if (dins == null || !_mida(dins, curt)) return null;
  for (final tolerancia in [2.5, 2.0, 1.5]) {
    final s = _suport(vores, dins!, tolerancia, 1);
    if (s.punts.length < 25) return null;
    dins = ajustaEllipses([s.punts])?.single;
    if (dins == null || !_mida(dins, curt)) return null;
  }
  var puntsDins = _suport(vores, dins!, 1.5, 1);
  if (puntsDins.cobertura < 0.25) return null;

  _Suport? puntsFora;
  var millor = dins;
  for (var k = 1.36; k < 1.47; k += 0.02) {
    final candidata = Ellipse(
      dins.centre,
      dins.semiMajor * k,
      dins.semiMenor * k,
      dins.angle,
    );
    final s = _suport(vores, candidata, 2.5, -1);
    if (s.punts.length >= 20 && s.cobertura > (puntsFora?.cobertura ?? 0)) {
      puntsFora = s;
      millor = candidata;
    }
  }
  if (puntsFora == null) return null;

  var fora = millor;
  var foraPunts = puntsFora;
  for (final tolerancia in [2.0, 1.5, 1.5]) {
    final parella = ajustaEllipses([puntsDins.punts, foraPunts.punts]);
    if (parella == null) return null;
    [dins, fora] = parella;
    puntsDins = _suport(vores, dins, tolerancia, 1);
    foraPunts = _suport(vores, fora, tolerancia, -1);
    if (puntsDins.punts.length < 20 || foraPunts.punts.length < 20) return null;
  }

  final anell = fora.semiMajor / dins!.semiMajor;
  final ci = puntsDins.cobertura, co = foraPunts.cobertura;
  if (!_mida(dins, curt) || anell <= _anellMinim || anell >= _anellMaxim) {
    return null;
  }
  if (ci < 0.4 || co < 0.25 || ci + co < 0.72) return null;
  return (dins, fora, ci + co);
}

/// La millor moneda d'una passada, amb la vora de fora en píxels de la foto.
(Ellipse, double)? _passada(
  Uint8List rgba,
  int ample,
  int alt,
  int costat,
  double contrast,
) {
  final k = max(1.0, min(ample, alt) / costat);
  final (daurat, w, h) = _daurat(rgba, ample, alt, k);
  final tracos = _tracos(daurat, w, h, contrast);
  final vores = [for (final t in tracos) ...t];

  final llargs = [
    for (final t in tracos)
      if (t.length >= 30) [for (final v in t) v.punt],
  ]..sort((a, b) => b.length - a.length);
  final candidats = llargs.take(40).toList();
  Offset mig(List<Offset> t) => t.reduce((a, b) => a + b) / t.length.toDouble();
  // La vora pot estar partida pel dit o un reflex: també per parelles.
  final llavors = [
    ...candidats,
    for (final (i, a) in candidats.indexed)
      for (final b in candidats.skip(i + 1))
        if ((mig(a) - mig(b)).distance < min(w, h) / 3) [...a, ...b],
  ];

  (Ellipse, double)? millor;
  for (final llavor in llavors) {
    final r = _prova(vores, llavor, min(w, h));
    if (r == null || r.$3 <= (millor?.$2 ?? 0)) continue;
    final (dins, fora, vist) = r;
    final anell = fora.semiMajor / dins.semiMajor;
    if (_anellDaurat(daurat, w, h, dins, anell)) millor = (fora, vist);
  }
  return millor == null ? null : (millor.$1.escalada(k), millor.$2);
}

bool _coincideixen(Ellipse a, Ellipse b) =>
    (a.centre - b.centre).distance < 0.08 * a.semiMajor &&
    (a.semiMajor - b.semiMajor).abs() < 0.08 * a.semiMajor &&
    (a.proporcio - b.proporcio).abs() < 0.1;

/// La vora de fora de la moneda, en píxels de la foto, o null si no n'hi ha cap
/// de clara. [rgba] són els píxels de la foto ja ben orientada.
Ellipse? detectaMoneda(Uint8List rgba, int ample, int alt) {
  final trobades = [
    for (final (costat, contrast) in _passades)
      ?_passada(rgba, ample, alt, costat, contrast),
  ];
  // Guanya l'oval que més passades repeteixen, ponderat per quant se'n veu.
  Ellipse? millor;
  var suport = 0.0;
  final repetides = <Ellipse>[];
  for (final (e, _) in trobades) {
    final iguals = trobades.where((t) => _coincideixen(e, t.$1)).toList();
    if (iguals.length < _coincidenciesMinimes) continue;
    repetides.add(e);
    final pes = iguals.fold(0.0, (s, t) => s + t.$2);
    if (pes > suport) {
      millor = e;
      suport = pes;
    }
  }
  // Si dos grups de passades en veuen mides diferents, la foto no la determina i
  // la fondària sortiria malament: millor marcar a mà.
  final dubtosa = repetides.any(
    (e) => (e.semiMajor - millor!.semiMajor).abs() > 0.1 * millor.semiMajor,
  );
  return dubtosa ? null : millor;
}
