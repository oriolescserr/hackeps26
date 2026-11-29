// El moviment de la peça, amb els mateixos casos que el script.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/danys/moviment.dart';
import 'package:rodi_vision/danys/regles.dart';

import 'contracte.dart';

const _alt = 240;

// El mateix soroll que el test del script.
int _soroll(int x, int y) {
  var n = (x * 374761393 + y * 668265263) & 0xFFFFFFFF;
  n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF;
  return (n ^ (n >> 16)) & 0xFF;
}

Gris _gris({required bool textura, int dx = 0, int dy = 0}) {
  final dades = Uint8List(Gris.ample * _alt);
  for (var y = 0; y < _alt; y++) {
    for (var x = 0; x < Gris.ample; x++) {
      dades[y * Gris.ample + x] = textura ? _soroll(x - dx, y - dy) : 90;
    }
  }
  return Gris(dades, _alt);
}

void main() {
  final casos = (llegeixContracte('casos_danys.json')['moviment'] as List)
      .cast<Map<String, dynamic>>();
  for (final c in casos) {
    test(c['nom'], () {
      final textura = c['textura'] as bool;
      final [dx, dy] = (c['salt'] as List).cast<int>();
      final [x, y, w, h] = [
        for (final v in (c['caixa'] as List).cast<num>()) v.toDouble(),
      ];
      final surt = mouPeca(
        _gris(textura: textura),
        _gris(textura: textura, dx: dx, dy: dy),
        Caixa(x, y, w, h),
        (c['escala'] as num).toDouble(),
      );
      final esperat = (c['surt'] as List?)?.cast<num>();
      expect(
        surt,
        esperat == null
            ? isNull
            : (esperat[0].toDouble(), esperat[1].toDouble()),
      );
    });
  }
}
