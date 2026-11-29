// De les sortides dels models a deteccions i peces, i els models que van a l'APK.

import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/contracte/taules.dart';
import 'package:rodi_vision/danys/detector.dart';
import 'package:rodi_vision/danys/imatge.dart';
import 'package:rodi_vision/danys/regles.dart';

/// El model mira un tros a la meitat de la mida, amb 10 px de vora a dalt.
final _tensor = Tensor(Float32List(0), .5, 0, 10);

/// Una sortida [files, n] buida, i com escriure-hi una columna.
(Float32List, void Function(int col, List<double> caixa, Map<int, double>))
_sortida(int files, int n) {
  final p = Float32List(files * n);
  return (
    p,
    (col, caixa, notes) {
      for (final (f, v) in caixa.indexed) {
        p[f * n + col] = v;
      }
      notes.forEach((f, v) => p[f * n + col] = v);
    },
  );
}

void main() {
  group('deteccionsDe', () {
    final files = 4 + Taules.classesDany.length;
    int fila(String classe) => 4 + Taules.classesDany.indexOf(classe);

    test('torna la caixa en píxels del fotograma', () {
      final (p, posa) = _sortida(files, 3);
      posa(1, [100, 60, 40, 20], {fila('scratch'): .5});
      final d = deteccionsDe(p, _tensor).single;
      expect(d.classe, 'scratch');
      expect(d.confianca, closeTo(.5, 1e-6));
      expect((d.caixa.x, d.caixa.y, d.caixa.w, d.caixa.h), (160, 80, 80, 40));
    });

    test('deixa fora les febles i els pneumàtics punxats', () {
      final (p, posa) = _sortida(files, 3);
      posa(0, [100, 60, 40, 20], {fila('dent'): .01});
      posa(1, [100, 60, 40, 20], {fila('flat_tire'): .99});
      expect(deteccionsDe(p, _tensor), isEmpty);
    });
  });

  group('pecesDe', () {
    final noms = Taules.pecesCotxe;
    final files = 4 + noms.length + 32;
    final capo = 4 + noms.indexOf('hood');
    final primeraMascara = 4 + noms.length;
    // El dany, dins de la caixa de la peça un cop passat a píxels del model.
    const dany = Caixa(100, 100, 100, 100);

    List<Peca> peces(double mascara) {
      final (p, posa) = _sortida(files, 2);
      posa(0, [100, 100, 160, 160], {capo: .9, primeraMascara: mascara});
      posa(1, [102, 100, 160, 160], {capo: .6, primeraMascara: mascara});
      final protos = Float32List(32 * 160 * 160)..fillRange(0, 160 * 160, 1);
      return pecesDe(p, protos, _tensor, dany);
    }

    test('dues caixes de la mateixa peça en són una, la més clara', () {
      final peca = peces(1).single;
      expect(peca.nom, 'hood');
      expect(peca.confianca, closeTo(.9, 1e-6));
    });

    test('compta els punts del dany dins la màscara', () {
      expect(peces(1).single.punts, 25);
      expect(peces(-1).single.punts, 0);
    });

    test('una peça dubtosa no surt', () {
      final (p, posa) = _sortida(files, 1);
      posa(0, [100, 100, 160, 160], {capo: .01});
      expect(pecesDe(p, Float32List(32 * 160 * 160), _tensor, dany), isEmpty);
    });
  });

  // No són al repositori: sense ells no es pot mirar.
  for (final MapEntry(key: nom, value: sha) in sha256Models.entries) {
    final fitxer = File('assets/models/$nom');
    test(
      '$nom és el que espera l\'app',
      () => expect('${sha256.convert(fitxer.readAsBytesSync())}', sha),
      skip: fitxer.existsSync() ? null : 'Falta $nom',
    );
  }
}
