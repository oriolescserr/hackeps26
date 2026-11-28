// Nivell 3: fondària del dibuix amb una moneda dreta dins la ranura.
//
// La moneda té una mida coneguda. Amb uns quants punts de la vora visible es
// reconstrueix el cercle sencer, també la part que la goma amaga. La fondària és el
// tros de cercle que queda per sota de la línia de la goma.
//
// Mateix càlcul que servidor/src/rodi/profunditat/moneda.py i prototip/moneda.html.
// El redreçat d'una moneda inclinada (mesuraInclinada) només és a l'app.

import 'dart:math';
import 'dart:ui' show Offset;

import 'ellipse.dart';

enum Moneda {
  unEuro('1 €', 23.25),
  dosEuros('2 €', 25.75);

  const Moneda(this.nom, this.diametreMm);
  final String nom;
  final double diametreMm;
}

class Cercle {
  const Cercle(this.centre, this.radi, this.errorRmsPx);
  final Offset centre;
  final double radi;
  final double errorRmsPx;
}

class MesuraMoneda {
  const MesuraMoneda({
    required this.profunditatMm,
    required this.mmPerPx,
    required this.errorAjustMm,
    required this.cercle,
  });

  final double profunditatMm;
  final double mmPerPx;

  /// Com de rodons són els punts. Més de 0,3 mm vol dir foto torta o punt mal posat.
  final double errorAjustMm;
  final Cercle cercle;
}

/// Cercle per mínims quadrats (x² + y² = a·x + b·y + c). Null si els punts no en fan cap.
Cercle? ajustaCercle(List<Offset> punts) {
  if (punts.length < 3) return null;
  final mx = punts.map((p) => p.dx).reduce((a, b) => a + b) / punts.length;
  final my = punts.map((p) => p.dy).reduce((a, b) => a + b) / punts.length;
  // Equacions normals 3×4, resoltes per Gauss amb pivot.
  final m = List.generate(3, (_) => List<double>.filled(4, 0));
  for (final p in punts) {
    final x = p.dx - mx, y = p.dy - my;
    final v = [x, y, 1.0];
    final z = x * x + y * y;
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 3; j++) {
        m[i][j] += v[i] * v[j];
      }
      m[i][3] += v[i] * z;
    }
  }
  for (var i = 0; i < 3; i++) {
    var k = i;
    for (var r = i + 1; r < 3; r++) {
      if (m[r][i].abs() > m[k][i].abs()) k = r;
    }
    final t = m[i];
    m[i] = m[k];
    m[k] = t;
    if (m[i][i].abs() < 1e-9) return null;
    for (var r = 0; r < 3; r++) {
      if (r == i) continue;
      final f = m[r][i] / m[i][i];
      for (var c = i; c < 4; c++) {
        m[r][c] -= f * m[i][c];
      }
    }
  }
  final a = m[0][3] / m[0][0], b = m[1][3] / m[1][1], c = m[2][3] / m[2][2];
  final cx = a / 2, cy = b / 2;
  final r2 = c + cx * cx + cy * cy;
  if (r2 <= 0) return null;
  final r = sqrt(r2);
  var suma = 0.0;
  for (final p in punts) {
    final d = sqrt(pow(p.dx - mx - cx, 2) + pow(p.dy - my - cy, 2)) - r;
    suma += d * d;
  }
  return Cercle(Offset(cx + mx, cy + my), r, sqrt(suma / punts.length));
}

/// Fondària a partir de punts de la vora i dos punts de la goma, en píxels de la foto.
MesuraMoneda? mesuraMoneda(
  List<Offset> vora,
  (Offset, Offset) goma,
  double diametreMm,
) {
  final cercle = ajustaCercle(vora);
  if (cercle == null) return null;
  final (p1, p2) = goma;
  final llargada = (p2 - p1).distance;
  if (llargada < 1) return null;
  var nx = -(p2.dy - p1.dy) / llargada, ny = (p2.dx - p1.dx) / llargada;
  // La normal ha d'apuntar cap a la part visible de la moneda.
  final costat = vora.fold(
    0.0,
    (s, p) => s + (p.dx - p1.dx) * nx + (p.dy - p1.dy) * ny,
  );
  if (costat < 0) (nx, ny) = (-nx, -ny);
  final alcadaCentre =
      (cercle.centre.dx - p1.dx) * nx + (cercle.centre.dy - p1.dy) * ny;
  final mmPerPx = diametreMm / (2 * cercle.radi);
  return MesuraMoneda(
    profunditatMm: (cercle.radi - alcadaCentre) * mmPerPx,
    mmPerPx: mmPerPx,
    errorAjustMm: cercle.errorRmsPx * mmPerPx,
    cercle: cercle,
  );
}

/// Fondària amb la moneda inclinada: es redrecen la vora i la goma fins que la
/// moneda és rodona i es fa el mateix càlcul.
MesuraMoneda? mesuraInclinada(
  Ellipse vora,
  (Offset, Offset) goma,
  double diametreMm,
) => mesuraMoneda(
  [
    for (var i = 0; i < 24; i++)
      vora.centre + Offset(cos(i * pi / 12), sin(i * pi / 12)) * vora.semiMajor,
  ],
  (vora.redreca(goma.$1), vora.redreca(goma.$2)),
  diametreMm,
);
