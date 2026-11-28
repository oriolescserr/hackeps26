// lib/contracte/taules.dart ha de ser una còpia exacta de contracte/taules.json.

import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/contracte/taules.dart';

import 'contracte.dart';

void main() {
  final json = llegeixContracte('taules.json');

  test('índexs de càrrega', () {
    final esperat = {
      for (final MapEntry(:key, :value)
          in (json['index_carrega_kg'] as Map).entries)
        int.parse(key as String): value,
    };
    expect(Taules.indexCarregaKg, equals(esperat));
  });

  test('índexs de velocitat', () {
    expect(Taules.indexVelocitatKmh, equals(json['index_velocitat_kmh']));
  });

  test('llindars del semàfor', () {
    expect(
      Taules.llindarsProfunditatMm,
      equals(json['llindars_profunditat_mm']),
    );
  });

  test('marques, models i extres, en el mateix ordre', () {
    expect(Taules.marques, equals(json['marques']));
    expect(Taules.models, equals(json['models']));
    expect(Taules.midesHabituals, equals(json['mides_habituals']));
    expect(
      Taules.extres.keys.toList(),
      equals((json['extres'] as Map).keys.toList()),
    );
    expect(Taules.extres, equals(json['extres']));
  });

  test('volta de 360°', () {
    final danys = json['danys'] as Map;
    expect(Taules.tipusDany, equals(danys['tipus']));
    expect(Taules.tipusLlanta, equals(danys['tipus_llanta']));
    expect(Taules.classesDany, equals(danys['classes']));
    expect(Taules.pecesCotxe, equals(danys['peces']));
    expect(Taules.zonesCotxe, equals(danys['zones']));
    expect(Taules.llindarsDanys, equals(danys['llindars']));
  });
}
