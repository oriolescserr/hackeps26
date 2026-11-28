// Troba la línia de la goma al costat de la moneda: la vora fosca de la ranura.
//
// És una ratlla més fosca que la goma dels dos costats, recta, que surt de la part
// de baix de la moneda cap enfora. Si n'hi ha més d'una, compta la més alta. Si no
// se'n veu cap de clara, no es proposa res.

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show Offset;

import 'ellipse.dart';

/// Cada passada: semieix de la moneda a la còpia reduïda, i a quants píxels de la
/// ratlla es compara amb la goma del costat.
const _passades = [(100.0, 10), (90.0, 9), (115.0, 11), (100.0, 13)];
const _coincidenciesMinimes = 3;

/// Quant més fosca ha de ser la ratlla (0 a 255).
const _contrastPunt = 11.0;
const _contrastLinia = 28.0;

/// [cap] és 1 si la ratlla surt de la moneda seguint l'angle, -1 si va al revés.
typedef _Linia = ({Offset contacte, double angle, int cap, double forca});

class _Gris {
  _Gris(Uint8List rgba, int ample, int alt, this.factor)
    : w = (ample / factor).round(),
      h = (alt / factor).round() {
    final cru = Float32List(w * h);
    for (var y = 0; y < h; y++) {
      final y0 = min(alt - 1, (y * factor).floor());
      final y1 = max(y0 + 1, min(alt, ((y + 1) * factor).floor()));
      for (var x = 0; x < w; x++) {
        final x0 = min(ample - 1, (x * factor).floor());
        final x1 = max(x0 + 1, min(ample, ((x + 1) * factor).floor()));
        var s = 0.0;
        for (var j = y0; j < y1; j++) {
          for (var i = x0; i < x1; i++) {
            final p = (j * ample + i) * 4;
            s += 0.299 * rgba[p] + 0.587 * rgba[p + 1] + 0.114 * rgba[p + 2];
          }
        }
        cru[y * w + x] = s / ((y1 - y0) * (x1 - x0));
      }
    }
    v = Float32List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var s = 0.0;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            final pes = (2 - dx.abs()) * (2 - dy.abs());
            s +=
                pes *
                cru[(y + dy).clamp(0, h - 1) * w + (x + dx).clamp(0, w - 1)];
          }
        }
        v[y * w + x] = s / 16;
      }
    }
  }

  final double factor;
  final int w, h;
  late final Float32List v;

  double a(double x, double y) =>
      v[y.round().clamp(0, h - 1) * w + x.round().clamp(0, w - 1)];
}

/// La ratlla més alta d'una passada, en píxels de la foto.
_Linia? _passada(
  Uint8List rgba,
  int ample,
  int alt,
  Ellipse moneda,
  double mida,
  int vora,
) {
  final gris = _Gris(rgba, ample, alt, moneda.semiMajor / mida);
  final e = moneda.escalada(1 / gris.factor);
  final c = cos(e.angle), s = sin(e.angle);
  final mitjaAlcada = sqrt(
    pow(e.semiMajor * s, 2) + pow(e.semiMenor * c, 2).toDouble(),
  );
  final mitjaAmplada = sqrt(
    pow(e.semiMajor * c, 2) + pow(e.semiMenor * s, 2).toDouble(),
  );
  bool dins(double x, double y) {
    final dx = x - e.centre.dx, dy = y - e.centre.dy;
    final p = (dx * c + dy * s) / e.semiMajor;
    final q = (-dx * s + dy * c) / e.semiMenor;
    return p * p + q * q < 1;
  }

  final llarg = e.semiMajor.round();
  final tram = (0.6 * e.semiMajor).round();
  final trobades = <_Linia>[];
  for (var graus = -44; graus <= 44; graus += 2) {
    final dx = cos(graus * pi / 180), dy = sin(graus * pi / 180);
    // Perpendicular a la ratlla.
    final nx = -dy, ny = dx;
    double fosc(double x, double y) =>
        min(
          gris.a(x + vora * nx, y + vora * ny),
          gris.a(x - vora * nx, y - vora * ny),
        ) -
        gris.a(x, y);

    for (final costat in [1, -1]) {
      for (
        var y0 = e.centre.dy + 0.25 * mitjaAlcada;
        y0 < e.centre.dy + 1.02 * mitjaAlcada;
        y0 += 2
      ) {
        if (!dins(e.centre.dx, y0)) continue;
        // Fins on la ratlla surt de la moneda.
        var sortida = 0;
        while (sortida < 1.4 * mitjaAmplada &&
            dins(
              e.centre.dx + costat * sortida * dx,
              y0 + costat * sortida * dy,
            )) {
          sortida++;
        }
        if (sortida >= 1.4 * mitjaAmplada) continue;

        final valors = <double>[];
        // Just sobre la recta, sense marge: diu si passa pel mig de la ratlla.
        var centrat = 0.0;
        for (var d = sortida + 4; d < sortida + 4 + llarg; d++) {
          if (valors.length == tram) break;
          final x = e.centre.dx + costat * d * dx, y = y0 + costat * d * dy;
          if (x < 0 || y < 0 || x >= gris.w - 1 || y >= gris.h - 1) break;
          final mig = fosc(x, y);
          centrat += max(0, mig);
          valors.add(
            max(
              mig,
              max(
                fosc(x + 1.5 * nx, y + 1.5 * ny),
                fosc(x - 1.5 * nx, y - 1.5 * ny),
              ),
            ),
          );
        }
        if (valors.length < tram) continue;
        final ple = valors.where((v) => v > _contrastPunt).length / tram;
        final inici =
            valors.take(20).where((v) => v > _contrastPunt).length / 20;
        if (ple < 0.75 || inici < 0.5) continue;
        valors.sort();
        final mediana = valors[tram ~/ 2];
        if (mediana < _contrastLinia) continue;
        trobades.add((
          contacte: Offset(
            e.centre.dx + costat * sortida * dx,
            y0 + costat * sortida * dy,
          ),
          angle: graus * pi / 180,
          cap: costat,
          forca: centrat,
        ));
      }
    }
  }
  if (trobades.isEmpty) return null;
  // La ratlla més alta; dins del seu gruix, la recta que passa més pel mig.
  final dalt = trobades.map((l) => l.contacte.dy).reduce(min);
  final millor = trobades
      .where((l) => l.contacte.dy - dalt < 0.16 * e.semiMajor)
      .reduce((a, b) => a.forca >= b.forca ? a : b);
  final fina = _afina(gris, millor, vora, llarg);
  return (
    contacte: fina.contacte * gris.factor,
    angle: fina.angle,
    cap: fina.cap,
    forca: fina.forca,
  );
}

/// La cerca va a salts de 2° i la ratlla té gruix: la recta es refà pel mig del
/// que és fosc al llarg d'ella.
_Linia _afina(_Gris gris, _Linia linia, int vora, int llarg) {
  var angle = linia.angle, origen = linia.contacte;
  for (var volta = 0; volta < 3; volta++) {
    final dir = Offset(cos(angle), sin(angle));
    final n = Offset(-dir.dy, dir.dx);
    double fosc(Offset p) =>
        min(
          gris.a(p.dx + vora * n.dx, p.dy + vora * n.dy),
          gris.a(p.dx - vora * n.dx, p.dy - vora * n.dy),
        ) -
        gris.a(p.dx, p.dy);

    // El costat de la ratlla: d'on és el contacte cap enfora de la moneda.
    final centres = <(double, double)>[];
    for (var t = 4.0; t < llarg; t += 2) {
      final base = origen + dir * (linia.cap * t);
      var suma = 0.0, pesos = 0.0;
      for (var o = -7.0; o <= 7; o++) {
        final pes = max(0.0, fosc(base + n * o) - _contrastPunt);
        suma += pes * o;
        pesos += pes;
      }
      if (pesos > 0) centres.add((linia.cap * t, suma / pesos));
    }
    if (centres.length < 10) break;
    final mt = centres.fold(0.0, (s, p) => s + p.$1) / centres.length;
    final mo = centres.fold(0.0, (s, p) => s + p.$2) / centres.length;
    var num = 0.0, den = 0.0;
    for (final (t, o) in centres) {
      num += (t - mt) * (o - mo);
      den += (t - mt) * (t - mt);
    }
    final pendent = num / den;
    origen += n * (mo - pendent * mt);
    angle += atan(pendent);
  }
  return (contacte: origen, angle: angle, cap: linia.cap, forca: linia.forca);
}

/// Dos punts de la línia de la goma, un a cada costat de la moneda, o null si no
/// se'n veu cap de clara. [rgba] són els píxels de la foto ja ben orientada.
(Offset, Offset)? detectaGoma(
  Uint8List rgba,
  int ample,
  int alt,
  Ellipse moneda,
) {
  final linies = [
    for (final (mida, vora) in _passades)
      ?_passada(rgba, ample, alt, moneda, mida, vora),
  ];
  bool iguals(_Linia a, _Linia b) {
    // Distància d'un contacte a l'altra recta: pot ser a l'altre costat.
    final d = b.contacte - a.contacte;
    final fora = (-sin(a.angle) * d.dx + cos(a.angle) * d.dy).abs();
    return fora < 0.07 * moneda.semiMajor &&
        (a.angle - b.angle).abs() < 7 * pi / 180;
  }

  for (final linia in linies) {
    if (linies.where((l) => iguals(linia, l)).length < _coincidenciesMinimes) {
      continue;
    }
    final dir = Offset(cos(linia.angle), sin(linia.angle));
    final d = moneda.centre - linia.contacte;
    final peu = linia.contacte + dir * (d.dx * dir.dx + d.dy * dir.dy);
    return (
      peu - dir * (0.8 * moneda.semiMajor),
      peu + dir * (0.8 * moneda.semiMajor),
    );
  }
  return null;
}
