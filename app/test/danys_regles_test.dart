// Les regles de la volta de 360°, amb els mateixos casos que el script.

import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/danys/regles.dart';

import 'contracte.dart';

Caixa _caixa(Object? c) {
  final [x, y, w, h] = (c! as List).cast<num>();
  return Caixa(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble());
}

Deteccio _det(Object? d) {
  final [classe as String, confianca as num, caixa] = d! as List;
  return Deteccio(classe, confianca.toDouble(), _caixa(caixa));
}

List<Peca> _peces(Object? llista) => [
  for (final p in llista! as List)
    Peca(
      (p as List)[0] as String,
      0.9,
      Caixa((p[1] as num).toDouble() - 10, 0, 20, 20),
      p[2] as int,
    ),
];

String _text(Deteccio d) =>
    '${d.classe} ${d.confianca} ${d.caixa.x} ${d.caixa.y}';

void main() {
  final casos = llegeixContracte('casos_danys.json');
  List<Map<String, dynamic>> de(String grup) =>
      (casos[grup] as List).cast<Map<String, dynamic>>();

  for (final c in de('neteja')) {
    test('neteja: ${c['nom']}', () {
      final surt = neteja((c['entra'] as List).map(_det));
      expect(surt.map(_text), [
        for (final d in c['surt'] as List) _text(_det(d)),
      ]);
    });
  }

  for (final c in de('rastres')) {
    test('rastres: ${c['nom']}', () {
      final mou = (c['moviment'] as List?)?.cast<num>();
      final ample = (c['ample'] as num).toDouble();
      final rastres = segueix(
        [
          for (final f in c['fotogrames'] as List)
            [for (final d in f as List) _det(d)],
        ],
        ample,
        (_, _, _) =>
            mou == null ? null : (mou[0].toDouble(), mou[1].toDouble()),
      );
      final persistents = rastres.where(persisteix).toList();
      expect(persistents, hasLength(c['persistents'] as int));
      expect(
        persistents.where((r) => !esReflex(r, ample)),
        hasLength(c['fixos'] as int),
      );
    });
  }

  for (final (i, c) in de('costat').indexed) {
    test('costat $i', () {
      expect(
        costat(_peces(c['peces']), (c['x'] as num).toDouble()),
        c['costat'],
      );
    });
  }

  for (final (i, c) in de('zona').indexed) {
    test('zona $i', () {
      final peca = pecaDelDany(_peces(c['peces']));
      if (c['zona'] == null) {
        expect(peca, isNull);
      } else {
        expect(nomZonaDany(peca!.nom, c['costat'] as String?), c['zona']);
        expect(nomTipusDany(c['classe'] as String, peca.nom), c['tipus']);
      }
    });
  }

  for (final (i, c) in de('possible').indexed) {
    test('possible $i', () {
      final caixa = Caixa(0, 0, (c['ample'] as num) * 100.0, 10);
      expect(
        esPossible(c['classe'] as String, c['peca'] as String, caixa, 100),
        c['possible'],
      );
    });
  }

  for (final c in de('fusio')) {
    test('fusió: ${c['nom']}', () {
      final entra = [
        for (final t in (c['entra'] as List).cast<List<dynamic>>())
          Troballa(
            zona: t[0] as String,
            tipus: t[1] as String,
            confianca: (t[2] as num).toDouble(),
            segons: (t[3] as num).toDouble(),
            inici: (t[4] as num).toDouble(),
            fi: (t[5] as num).toDouble(),
          ),
      ];
      expect(fusiona(entra), [
        for (final i in c['surt'] as List) entra[i as int],
      ]);
    });
  }

  for (final (i, c) in de('finestra').indexed) {
    test('finestra $i', () {
      final [w as int, h as int] = c['mida'] as List;
      final (x, y, ww, hh) = finestra(_caixa(c['caixa']), w, h);
      expect([x, y, ww, hh], c['finestra']);
    });
  }
}
