// Els píxels de la volta de 360°: tensor del model, gris petit i foto marcada.

import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'moviment.dart';
import 'regles.dart';

/// Un fotograma dret, en RGBA.
class Fotograma {
  const Fotograma(this.ample, this.alt, this.rgba);

  final int ample, alt;
  final Uint8List rgba;
}

/// El que el model necessita d'un tros de fotograma, i com tornar-ne les caixes.
class Tensor {
  const Tensor(this.dades, this.k, this.dx, this.dy);

  static const costat = 640;

  final Float32List dades;
  final double k;
  final int dx, dy;

  Caixa caixa(double cx, double cy, double w, double h) =>
      Caixa((cx - w / 2 - dx) / k, (cy - h / 2 - dy) / k, w / k, h / k);
}

/// Encaixa el tros a 640×640 amb vores grises (114), en RGB de 0 a 1 i per canals.
Tensor prepara(Fotograma f, (int, int, int, int) tros) {
  const c = Tensor.costat;
  final (x0, y0, w, h) = tros;
  final k = c / max(w, h);
  final nw = (w * k).round(), nh = (h * k).round();
  final dx = (c - nw) ~/ 2, dy = (c - nh) ~/ 2;
  final surt = Float32List(3 * c * c)..fillRange(0, 3 * c * c, 114 / 255);
  // Bilineal amb els centres alineats, com el resize d'OpenCV del script.
  final cols = Int32List(nw), pesos = Float64List(nw);
  for (var x = 0; x < nw; x++) {
    final s = ((x + 0.5) * w / nw - 0.5).clamp(0.0, w - 1.0);
    cols[x] = min(s.toInt(), max(0, w - 2));
    pesos[x] = s - cols[x];
  }
  final p = f.rgba;
  final dreta = w > 1 ? 4 : 0, baix = h > 1 ? f.ample * 4 : 0;
  for (var y = 0; y < nh; y++) {
    final s = ((y + 0.5) * h / nh - 0.5).clamp(0.0, h - 1.0);
    final fila = min(s.toInt(), max(0, h - 2));
    final b = s - fila;
    for (var x = 0; x < nw; x++) {
      final i = ((y0 + fila) * f.ample + x0 + cols[x]) * 4;
      final a = pesos[x];
      final lloc = (y + dy) * c + x + dx;
      for (var canal = 0; canal < 3; canal++) {
        final j = i + canal;
        final dalt = p[j] * (1 - a) + p[j + dreta] * a;
        final sota = p[j + baix] * (1 - a) + p[j + baix + dreta] * a;
        surt[canal * c * c + lloc] = (dalt * (1 - b) + sota * b).round() / 255;
      }
    }
  }
  return Tensor(surt, k, dx, dy);
}

/// La mitjana de cada bloc, en grisos, per mesurar moviments.
Gris enGris(Fotograma f) {
  const w = Gris.ample;
  final h = (f.alt * w / f.ample).round();
  final surt = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    final y0 = y * f.alt ~/ h, y1 = max(y0 + 1, (y + 1) * f.alt ~/ h);
    for (var x = 0; x < w; x++) {
      final x0 = x * f.ample ~/ w, x1 = max(x0 + 1, (x + 1) * f.ample ~/ w);
      var suma = 0;
      for (var yy = y0; yy < y1; yy++) {
        for (var xx = x0; xx < x1; xx++) {
          final i = (yy * f.ample + xx) * 4;
          suma += 299 * f.rgba[i] + 587 * f.rgba[i + 1] + 114 * f.rgba[i + 2];
        }
      }
      surt[y * w + x] = (suma / (1000 * (y1 - y0) * (x1 - x0))).round();
    }
  }
  return Gris(surt, h);
}

/// El que s'afegeix per banda a la caixa del model perquè l'anella no tapi el dany.
double margeAnella(int ample) => ample / 40;

/// El gruix de l'anella en una foto d'aquest ample.
double gruixAnella(double ample) => max(2.0, ample / 160);

/// La mateixa foto marcada per a un dany encerclat amb el dit: l'anella passa per
/// on diu [zona]. Si no hi cap en el tros 4:3, queda la foto sencera.
Uint8List fotoEncerclada(Fotograma f, Caixa zona) {
  final marge = margeAnella(f.ample);
  final (cx, cy) = zona.centre;
  final w = max(0.0, zona.w - 2 * marge), h = max(0.0, zona.h - 2 * marge);
  return fotoMarcada(
    f,
    Caixa(cx - w / 2, cy - h / 2, w, h),
    sencera: zona.h > f.ample * 3 / 4,
  );
}

/// El tros 4:3 del fotograma on es veu el dany, en JPEG i amb una anella groga de Rodi.
Uint8List fotoMarcada(Fotograma f, Caixa caixa, {bool sencera = false}) {
  final (_, y0, w, h) = sencera
      ? (0, 0, f.ample, f.alt)
      : finestra(caixa, f.ample, f.alt);
  final foto = img.copyCrop(
    img.Image.fromBytes(
      width: f.ample,
      height: f.alt,
      bytes: f.rgba.buffer,
      bytesOffset: f.rgba.offsetInBytes,
      numChannels: 4,
    ),
    x: 0,
    y: y0,
    width: w,
    height: h,
  );
  final (cx, cy) = caixa.centre;
  final marge = margeAnella(w);
  final rx = caixa.w / 2 + marge, ry = caixa.h / 2 + marge;
  final gruix = gruixAnella(w.toDouble());
  final groc = img.ColorRgb8(0xF6, 0xD0, 0x00);
  final tinta = img.ColorRgb8(0x36, 0x37, 0x3A);
  // Distància aproximada de cada píxel a l'el·lipse.
  for (final p in foto) {
    final ex = (p.x - cx) / rx, ey = (p.y - (cy - y0)) / ry;
    final r = sqrt(ex * ex + ey * ey);
    if (r < 0.2) continue;
    final gx = ex / rx, gy = ey / ry;
    final d = (r - 1).abs() * r / sqrt(gx * gx + gy * gy);
    if (d <= gruix / 2) {
      p.setRgba(groc.r, groc.g, groc.b, 255);
    } else if (d <= gruix / 2 + 1.5) {
      p.setRgba(tinta.r, tinta.g, tinta.b, 255);
    }
  }
  return img.encodeJpg(foto, quality: 90);
}
