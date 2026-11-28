// Nivell 1. Els casos són els mateixos que passa el servidor (contracte/casos_flanc.json).

import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/flanc/regles.dart';

import 'contracte.dart';

void main() {
  final fitxer = llegeixContracte('casos_flanc.json');
  final avui = DateTime.parse(fitxer['avui'] as String);

  group('casos compartits', () {
    for (final cas in (fitxer['casos'] as List).cast<Map<String, dynamic>>()) {
      test(cas['nom'] as String, () {
        final json = llegeixText(cas['text'] as String, avui: avui).toJson()
          ..remove('avisos');
        expect(json, equals(cas['esperat']));
      });
    }
  });

  test('la línia neta es torna a llegir igual', () {
    for (final cas in (fitxer['casos'] as List).cast<Map<String, dynamic>>()) {
      final dades = llegeixText(cas['text'] as String, avui: avui);
      final relectura = llegeixText(dades.textCanonic, avui: avui);
      expect(
        relectura.mida?.toString(),
        dades.mida?.toString(),
        reason: cas['nom'] as String,
      );
      expect(
        relectura.dot?.codi,
        dades.dot?.codi,
        reason: cas['nom'] as String,
      );
      expect(relectura.extres, dades.extres, reason: cas['nom'] as String);
    }
  });

  test('puntuació', () {
    expect(
      puntuacio(llegeixText('MICHELIN 205/55 R16 91V DOT 3423', avui: avui)),
      puntuacioMaxima,
    );
    expect(puntuacio(llegeixText('', avui: avui)), 0);
  });
}
