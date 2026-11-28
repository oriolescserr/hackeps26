// Una moneda que no es mira de cara surt ovalada. Aquí hi ha l'el·lipse, el seu
// ajust a punts d'una foto i com es redreça fins a tornar a ser rodona.

import 'dart:math';
import 'dart:ui' show Offset;

class Ellipse {
  const Ellipse(this.centre, this.semiMajor, this.semiMenor, this.angle);
  final Offset centre;
  final double semiMajor;
  final double semiMenor;

  /// Direcció de l'eix gran, en radians.
  final double angle;

  /// 1 és una rodona; com més petit, més inclinada la moneda.
  double get proporcio => semiMenor / semiMajor;

  Ellipse escalada(double k) =>
      Ellipse(centre * k, semiMajor * k, semiMenor * k, angle);

  /// El punt de la vora al paràmetre [t] (0 a 2π).
  Offset punt(double t) {
    final c = cos(angle), s = sin(angle);
    final x = semiMajor * cos(t), y = semiMenor * sin(t);
    return centre + Offset(x * c - y * s, x * s + y * c);
  }

  /// Estira l'eix petit fins que la moneda és rodona, de radi [semiMajor]. Val per
  /// a qualsevol punt del pla de la cara de la moneda, també els de la goma.
  Offset redreca(Offset p) {
    final c = cos(angle), s = sin(angle);
    final d = p - centre;
    final u = d.dx * c + d.dy * s;
    final v = (-d.dx * s + d.dy * c) / proporcio;
    return centre + Offset(u * c - v * s, u * s + v * c);
  }
}

/// El·lipses amb el mateix centre, forma i gir però mides diferents, una per cada
/// grup de punts (les dues vores de l'anell daurat). Null si no en surten.
List<Ellipse>? ajustaEllipses(List<List<Offset>> grups) {
  final tots = [for (final g in grups) ...g];
  final n = 4 + grups.length;
  if (tots.length < n + 1) return null;
  final m = tots.reduce((a, b) => a + b) / tots.length.toDouble();
  final escala = sqrt(
    tots.fold(0.0, (s, p) => s + (p - m).distanceSquared) / (2 * tots.length),
  );
  if (escala == 0) return null;

  // A(x² − y²) + Bxy + Dx + Ey + Fj = −y², amb C = 1 − A. Mínims quadrats.
  final sistema = List.generate(n, (_) => List<double>.filled(n + 1, 0));
  final fila = List<double>.filled(n, 0);
  for (final (j, grup) in grups.indexed) {
    for (final p in grup) {
      final x = (p.dx - m.dx) / escala, y = (p.dy - m.dy) / escala;
      fila.fillRange(0, n, 0);
      fila[0] = x * x - y * y;
      fila[1] = x * y;
      fila[2] = x;
      fila[3] = y;
      fila[4 + j] = 1;
      for (var r = 0; r < n; r++) {
        if (fila[r] == 0) continue;
        for (var c = 0; c < n; c++) {
          sistema[r][c] += fila[r] * fila[c];
        }
        sistema[r][n] += fila[r] * -y * y;
      }
    }
  }
  final sol = _resol(sistema);
  if (sol == null) return null;

  final a = sol[0], b = sol[1] / 2, c = 1 - a, d = sol[2], e = sol[3];
  final det = a * c - b * b;
  final mig = (a + c) / 2;
  final delta = sqrt(pow((a - c) / 2, 2) + b * b);
  final petit = mig - delta, gran = mig + delta;
  if (det <= 0 || petit <= 0) return null;
  final cx = (-d * c + b * e) / (2 * det), cy = (-a * e + b * d) / (2 * det);
  // L'eix gran de l'el·lipse és el del valor propi petit.
  final angle = delta < 1e-12
      ? 0.0
      : (b.abs() > 1e-12 ? atan2(petit - a, b) : (a <= c ? 0.0 : pi / 2));

  final resultat = <Ellipse>[];
  for (var j = 0; j < grups.length; j++) {
    final k = a * cx * cx + 2 * b * cx * cy + c * cy * cy - sol[4 + j];
    if (k <= 0) return null;
    resultat.add(
      Ellipse(
        m + Offset(cx, cy) * escala,
        sqrt(k / petit) * escala,
        sqrt(k / gran) * escala,
        angle,
      ),
    );
  }
  return resultat;
}

/// Gauss amb pivot sobre la matriu ampliada.
List<double>? _resol(List<List<double>> m) {
  final n = m.length;
  for (var i = 0; i < n; i++) {
    var k = i;
    for (var r = i + 1; r < n; r++) {
      if (m[r][i].abs() > m[k][i].abs()) k = r;
    }
    final t = m[i];
    m[i] = m[k];
    m[k] = t;
    if (m[i][i].abs() < 1e-9) return null;
    for (var r = 0; r < n; r++) {
      if (r == i) continue;
      final f = m[r][i] / m[i][i];
      for (var c = i; c <= n; c++) {
        m[r][c] -= f * m[i][c];
      }
    }
  }
  return [for (var i = 0; i < n; i++) m[i][n] / m[i][i]];
}
