// Redreça una línia de text que ressegueix el cercle del pneumàtic.
//
// El dit que repassa les lletres (o tres punts: inici, mig i final) defineix l'arc. Es
// treu una franja a banda i banda de l'arc i es posa recta, com fan els sistemes
// industrials de lectura de flancs (polar → cartesià). Les proves amb ML Kit
// mostren que redreçar és el que li permet veure la mida.

import 'dart:math';

import 'package:image/image.dart' as img;

typedef Punt = ({double x, double y});

/// L'arc (o recta, si els punts estan alineats) que passa pels tres punts.
class Arc {
  Arc._(this.punt, this.longitud);

  /// Punt de la franja: `t` va de 0 a 1 al llarg del text (en sentit de lectura) i
  /// `d` és la distància perpendicular, positiva cap a dalt de les lletres.
  final Punt Function(double t, double d) punt;

  /// Longitud de la línia en píxels de la foto.
  final double longitud;

  /// L'arc que segueix el dit. El pols tremola: s'hi ajusta una corba suau, una mica
  /// més llarga que el traç perquè el dit acostuma a començar dins de la primera
  /// lletra. Null si el traç és massa curt.
  static Arc? trac(List<Punt> punts, {double llargadaMinima = 1}) {
    if (punts.length < 2) return null;
    final a = punts.first, b = punts.last;
    final corda = sqrt(pow(b.x - a.x, 2) + pow(b.y - a.y, 2));
    if (corda < llargadaMinima) return null;
    // Eixos sobre la corda: u al llarg (0 a 1), v de través.
    final ux = (b.x - a.x) / corda, uy = (b.y - a.y) / corda;
    final us = <double>[], vs = <double>[];
    for (final p in punts) {
      final dx = p.x - a.x, dy = p.y - a.y;
      us.add((dx * ux + dy * uy) / corda);
      vs.add(-dx * uy + dy * ux);
    }
    final (q0, q1, q2) = _parabola(us, vs);
    Punt sobre(double u) {
      final v = q0 + q1 * u + q2 * u * u;
      return (
        x: a.x + ux * corda * u - uy * v,
        y: a.y + uy * corda * u + ux * v,
      );
    }

    const marge = .1;
    final arc = Arc(sobre(0), sobre(.5), sobre(1));
    const total = 1 + 2 * marge;
    return Arc._(
      (t, d) => arc.punt(t * total - marge, d),
      arc.longitud * total,
    );
  }

  factory Arc(Punt a, Punt b, Punt c) {
    final det = 2 * ((b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x));
    final corda = sqrt(pow(c.x - a.x, 2) + pow(c.y - a.y, 2));
    // Gairebé alineats: una recta. La part de dalt és la que queda més amunt a la foto.
    if (det.abs() < 1e-3 * corda * corda) {
      var (ux, uy) = ((c.x - a.x) / corda, (c.y - a.y) / corda);
      var inici = a;
      if (ux < 0) (ux, uy, inici) = (-ux, -uy, c);
      final (nx, ny) = (uy, -ux); // perpendicular cap amunt
      return Arc._(
        (t, d) => (
          x: inici.x + ux * corda * t + nx * d,
          y: inici.y + uy * corda * t + ny * d,
        ),
        corda,
      );
    }
    final a2 = a.x * a.x + a.y * a.y,
        b2 = b.x * b.x + b.y * b.y,
        c2 = c.x * c.x + c.y * c.y;
    final cx = (a2 * (b.y - c.y) + b2 * (c.y - a.y) + c2 * (a.y - b.y)) / det;
    final cy = (a2 * (c.x - b.x) + b2 * (a.x - c.x) + c2 * (b.x - a.x)) / det;
    final r = sqrt(pow(a.x - cx, 2) + pow(a.y - cy, 2));
    double angle(Punt p) => atan2(p.y - cy, p.x - cx);
    double gir(double x) => (x + pi) % (2 * pi) - pi; // a (-π, π]
    // Escombrat de a a c passant per b.
    final ia = angle(a), ib = gir(angle(b) - ia);
    var ic = gir(angle(c) - ia);
    if (ib.sign != ic.sign || ib.abs() > ic.abs()) ic -= 2 * pi * ic.sign;
    // Les lletres d'un flanc miren cap enfora i es llegeixen en sentit horari
    // (angle creixent amb la y cap avall): si s'han marcat al revés, es giren.
    final (inici, escombrat) = ic >= 0 ? (ia, ic) : (ia + ic, -ic);
    return Arc._((t, d) {
      final ang = inici + escombrat * t;
      final radi = r + d;
      return (x: cx + radi * cos(ang), y: cy + radi * sin(ang));
    }, r * escombrat);
  }
}

/// Mínims quadrats de v = q0 + q1·u + q2·u². Amb pocs punts diferents, una recta.
(double, double, double) _parabola(List<double> us, List<double> vs) {
  var s0 = 0.0, s1 = 0.0, s2 = 0.0, s3 = 0.0, s4 = 0.0;
  var t0 = 0.0, t1 = 0.0, t2 = 0.0;
  for (final (i, u) in us.indexed) {
    final v = vs[i];
    s0 += 1;
    s1 += u;
    s2 += u * u;
    s3 += u * u * u;
    s4 += u * u * u * u;
    t0 += v;
    t1 += u * v;
    t2 += u * u * v;
  }
  double det(
    double a,
    double b,
    double c, //
    double d,
    double e,
    double f,
    double g,
    double h,
    double i,
  ) => a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g);
  final d = det(s0, s1, s2, s1, s2, s3, s2, s3, s4);
  if (us.length < 4 || d.abs() < 1e-9) return (0, 0, 0);
  return (
    det(t0, s1, s2, t1, s2, s3, t2, s3, s4) / d,
    det(s0, t0, s2, s1, t1, s3, s2, t2, s4) / d,
    det(s0, s1, t0, s1, s2, t1, s2, s3, t2) / d,
  );
}

/// La franja recta de `migAlt` píxels a banda i banda de l'arc, a `escala` vegades
/// la mida de la foto (com a molt `ampleMaxim` píxels d'ample).
img.Image desenrotlla(
  img.Image foto,
  Arc arc, {
  required double migAlt,
  double escala = 2,
  int ampleMaxim = 2400,
}) {
  final ample = min(ampleMaxim, max(1, (arc.longitud * escala).round()));
  final alt = max(1, (2 * migAlt * ample / arc.longitud).round());
  final sortida = img.Image(width: ample, height: alt);
  for (var x = 0; x < ample; x++) {
    final t = ample == 1 ? 0.0 : x / (ample - 1);
    for (var y = 0; y < alt; y++) {
      final d = migAlt - 2 * migAlt * (alt == 1 ? 0.5 : y / (alt - 1));
      final p = arc.punt(t, d);
      final px = foto.getPixelInterpolate(
        p.x.clamp(0, foto.width - 1),
        p.y.clamp(0, foto.height - 1),
        interpolation: img.Interpolation.linear,
      );
      sortida.setPixel(x, y, px);
    }
  }
  return sortida;
}
