// Quant es mou la peça que envolta un dany entre dos fotogrames.
//
// Bessona de script/src/rodi/danys/moviment.py. Busca l'anella del voltant de la
// caixa (sense la caixa, que és el que es vol jutjar) al segon fotograma, amb
// correlació normalitzada.

import 'dart:math';
import 'dart:typed_data';

import 'regles.dart';

/// Un fotograma petit en grisos, d'[ample] píxels.
class Gris {
  const Gris(this.dades, this.alt);

  static const ample = 160;

  final Uint8List dades;
  final int alt;
}

const _cercaX = 56, _cercaY = 40;

/// [escala]: píxels del fotograma per píxel de gris.
Punt2? mouPeca(Gris a, Gris b, Caixa caixa, double escala) {
  const w = Gris.ample;
  final h = a.alt;
  final x0 = caixa.x / escala, y0 = caixa.y / escala;
  final cw = caixa.w / escala, ch = caixa.h / escala;
  final marge = max(10.0, min(20.0, max(cw, ch) / 2));
  final xs = <int>[], ys = <int>[];
  for (
    var y = max(0, (y0 - marge).toInt());
    y < min(h, (y0 + ch + marge).toInt() + 1);
    y += 2
  ) {
    for (
      var x = max(0, (x0 - marge).toInt());
      x < min(w, (x0 + cw + marge).toInt() + 1);
      x += 2
    ) {
      if (x < x0 || x > x0 + cw || y < y0 || y > y0 + ch) {
        xs.add(x);
        ys.add(y);
      }
    }
  }
  final n = xs.length;
  if (n < 40) return null;
  final motlle = Float64List(n);
  final llocs = Int32List(n);
  var mitjana = 0.0;
  for (var i = 0; i < n; i++) {
    llocs[i] = ys[i] * w + xs[i];
    motlle[i] = a.dades[llocs[i]].toDouble();
    mitjana += motlle[i] / n;
  }
  var norma = 0.0;
  for (var i = 0; i < n; i++) {
    motlle[i] -= mitjana;
    norma += motlle[i] * motlle[i];
  }
  norma = sqrt(norma);
  if (norma < 4 * sqrt(n)) return null; // llis: no hi ha res per seguir
  final minX = xs.reduce(min), maxX = xs.reduce(max);
  final minY = ys.reduce(min), maxY = ys.reduce(max);
  var nota = double.negativeInfinity;
  Punt2? millor;
  for (var dy = -_cercaY; dy <= _cercaY; dy++) {
    if (minY + dy < 0 || maxY + dy >= h) continue;
    for (var dx = -_cercaX; dx <= _cercaX; dx++) {
      if (minX + dx < 0 || maxX + dx >= w) continue;
      final salt = dy * w + dx;
      var suma = 0, quadrats = 0;
      var creuat = 0.0;
      for (var i = 0; i < n; i++) {
        final v = b.dades[llocs[i] + salt];
        suma += v;
        quadrats += v * v;
        creuat += v * motlle[i];
      }
      final variacio = max(0.0, quadrats - suma * suma / n);
      final c = creuat / (sqrt(variacio) * norma + 1e-6);
      if (c > nota) {
        nota = c;
        millor = (dx * escala, dy * escala);
      }
    }
  }
  return nota < llindarDany('coincidencia') ? null : millor;
}
