// La foto de la moneda amb la mesura dibuixada a sobre: el cercle ajustat i la línia
// de la goma. És la foto que va a l'informe.

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show Offset;

import 'package:image/image.dart' as img;

/// Colors del dibuix (rodi.css): `--rodi` per a la moneda, `--signal` per a la goma.
const colorCercle = (0xF6, 0xD0, 0x00);
const colorGoma = (0xE6, 0x59, 0x00);

/// Torna un JPEG de costat llarg [costatMaxim] com a molt, amb el [contorn] de la
/// moneda tancat i la línia de la [goma] allargada per banda i banda. Els punts són
/// en píxels de la foto original.
Uint8List marcaFoto(
  Uint8List rgba,
  int ample,
  int alt, {
  required List<Offset> contorn,
  required (Offset, Offset) goma,
  int costatMaxim = 1400,
}) {
  var foto = img.Image.fromBytes(
    width: ample,
    height: alt,
    bytes: rgba.buffer,
    bytesOffset: rgba.offsetInBytes,
    numChannels: 4,
  );
  final k = min(1.0, costatMaxim / max(ample, alt));
  if (k < 1) {
    foto = img.copyResize(
      foto,
      width: (ample * k).round(),
      height: (alt * k).round(),
      interpolation: img.Interpolation.average,
    );
  }
  final gruix = max(3, (min(foto.width, foto.height) / 220).round());
  final groc = img.ColorRgb8(colorCercle.$1, colorCercle.$2, colorCercle.$3);
  final taronja = img.ColorRgb8(colorGoma.$1, colorGoma.$2, colorGoma.$3);

  void linia(Offset a, Offset b, img.Color color) => img.drawLine(
    foto,
    x1: (a.dx * k).round(),
    y1: (a.dy * k).round(),
    x2: (b.dx * k).round(),
    y2: (b.dy * k).round(),
    color: color,
    thickness: gruix,
  );

  for (var i = 0; i < contorn.length; i++) {
    linia(contorn[i], contorn[(i + 1) % contorn.length], groc);
  }
  final (a, b) = goma;
  final d = b - a;
  final llarg = d.distance;
  if (llarg > 0) {
    final extra = d / llarg * (.15 * llarg + 20);
    linia(a - extra, b + extra, taronja);
  }
  return img.encodeJpg(foto, quality: 85);
}
