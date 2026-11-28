// Regles de la volta de 360°: de les deteccions de cada fotograma als danys.
//
// Bessones de script/src/rodi/danys/regles.py. Funcions pures: els píxels i els
// models queden fora.

import 'dart:math';

import '../contracte/taules.dart';

typedef Punt2 = (double, double);

double llindarDany(String nom) => Taules.llindarsDanys[nom]!.toDouble();

/// Rectangle en píxels del fotograma: cantonada de dalt a l'esquerra i mida.
class Caixa {
  const Caixa(this.x, this.y, this.w, this.h);

  final double x, y, w, h;

  Punt2 get centre => (x + w / 2, y + h / 2);

  double iou(Caixa b) {
    final iw = min(x + w, b.x + b.w) - max(x, b.x);
    final ih = min(y + h, b.y + b.h) - max(y, b.y);
    if (iw <= 0 || ih <= 0) return 0;
    return iw * ih / (w * h + b.w * b.h - iw * ih);
  }

  Caixa mou(Punt2 d) => Caixa(x + d.$1, y + d.$2, w, h);
}

class Deteccio {
  const Deteccio(this.classe, this.confianca, this.caixa);

  final String classe;
  final double confianca;
  final Caixa caixa;
}

/// Una detecció en un fotograma. [moviment] és el de la peça des de la vista anterior.
class Vista {
  const Vista(this.fotograma, this.deteccio, [this.moviment]);

  final int fotograma;
  final Deteccio deteccio;
  final Punt2? moviment;
}

class Rastre {
  Rastre(this.classe, this.vistes);

  final String classe;
  final List<Vista> vistes;

  double get confianca => vistes.map((v) => v.deteccio.confianca).reduce(max);
}

class Peca {
  const Peca(this.nom, this.confianca, this.caixa, [this.punts = 0]);

  final String nom;
  final double confianca;
  final Caixa caixa;

  /// Quants dels 25 punts de la graella del dany cauen dins de la peça.
  final int punts;
}

/// Quant s'ha mogut la peça que envolta la caixa entre dos fotogrames.
typedef Moviment = Punt2? Function(int de, int a, Caixa caixa);

// ---- Deteccions ----

/// La confiança mínima de la classe. Null si no és un dany de la carrosseria.
double? llindarClasse(String classe) {
  if (!Taules.tipusDany.containsKey(classe)) return null;
  return llindarDany(switch (classe) {
    'broken_lamp' => 'confianca_llum',
    'shattered_glass' => 'confianca_vidre',
    _ => 'confianca',
  });
}

/// Dos quadrats del costat curt, un a cada punta.
///
/// El fotograma sencer no hi és: a l'A142 no hi cabia de temps.
List<(int, int, int, int)> passades(int w, int h) {
  final c = min(w, h);
  return [(0, 0, c, c), (w - c, h - c, c, c)];
}

/// Treu les que es repeteixen entre passades (NMS per classe).
List<Deteccio> neteja(Iterable<Deteccio> deteccions) {
  final surt = <Deteccio>[];
  for (final d in _perConfianca(deteccions)) {
    final minim = llindarClasse(d.classe);
    if (minim == null || d.confianca < minim) continue;
    if (surt.every(
      (s) => d.classe != s.classe || d.caixa.iou(s.caixa) <= llindarDany('iou'),
    )) {
      surt.add(d);
    }
  }
  return surt;
}

/// De més a menys confiança; les iguals, en l'ordre en què venien.
List<Deteccio> _perConfianca(Iterable<Deteccio> deteccions) {
  final llista = deteccions.indexed.toList()
    ..sort((a, b) {
      final c = b.$2.confianca.compareTo(a.$2.confianca);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
  return [for (final (_, d) in llista) d];
}

// ---- Seguiment ----

double _dist(Punt2 a, Punt2 b) {
  final dx = a.$1 - b.$1, dy = a.$2 - b.$2;
  return sqrt(dx * dx + dy * dy);
}

bool _aProp(Caixa a, Caixa b, double ample) =>
    a.iou(b) >= 0.1 || _dist(a.centre, b.centre) <= 0.06 * ample;

/// Uneix les deteccions del mateix dany. Pot faltar en un fotograma entremig.
List<Rastre> segueix(
  List<List<Deteccio>> fotogrames,
  double ample,
  Moviment moviment,
) {
  final rastres = <Rastre>[];
  for (final (i, deteccions) in fotogrames.indexed) {
    final ocupats = <int>{};
    final previstes = <int, Punt2?>{};
    for (final d in _perConfianca(deteccions)) {
      (double, int)? millor;
      for (final (k, r) in rastres.indexed) {
        final ultima = r.vistes.last;
        if (r.classe != d.classe ||
            ocupats.contains(k) ||
            i - ultima.fotograma > 2) {
          continue;
        }
        final caixa = ultima.deteccio.caixa;
        final mou = previstes.putIfAbsent(
          k,
          () => moviment(ultima.fotograma, i, caixa),
        );
        final llocs = mou == null ? [caixa] : [caixa.mou(mou), caixa];
        if (!llocs.any((x) => _aProp(x, d.caixa, ample))) continue;
        final dist = llocs
            .map((x) => _dist(x.centre, d.caixa.centre))
            .reduce(min);
        if (millor == null || dist < millor.$1) millor = (dist, k);
      }
      if (millor == null) {
        rastres.add(Rastre(d.classe, [Vista(i, d)]));
        ocupats.add(rastres.length - 1);
      } else {
        final k = millor.$2;
        rastres[k].vistes.add(Vista(i, d, previstes[k]));
        ocupats.add(k);
      }
    }
  }
  return rastres;
}

/// Un sol fotograma mai no és un dany. Si cap vista és clara, en calen més.
bool persisteix(Rastre r) {
  final forta = r.confianca >= llindarDany('confianca_forta');
  return r.vistes.length >=
      llindarDany(forta ? 'fotogrames' : 'fotogrames_febles');
}

/// Un reflex no es mou amb la peça. Si la peça gairebé no s'ha mogut, no se sap.
bool esReflex(Rastre r, double ample) {
  var peca = (0.0, 0.0), caixa = (0.0, 0.0);
  for (var i = 1; i < r.vistes.length; i++) {
    final mou = r.vistes[i].moviment;
    if (mou == null) continue;
    final a = r.vistes[i - 1].deteccio.caixa.centre;
    final b = r.vistes[i].deteccio.caixa.centre;
    peca = (peca.$1 + mou.$1, peca.$2 + mou.$2);
    caixa = (caixa.$1 + b.$1 - a.$1, caixa.$2 + b.$2 - a.$2);
  }
  final total = _dist(peca, (0, 0));
  if (total < llindarDany('moviment_minim') * ample) return false;
  return _dist(peca, caixa) / total > llindarDany('reflex');
}

// ---- On és ----

/// On cau cada peça al llarg del cotxe, del morro (0) a la cua (5).
const _allarg = {
  'front-bumper': 0,
  'grille': 0,
  'headlight': 0,
  'front-wheel': 1,
  'fender': 1,
  'front-door': 2,
  'front-window': 2,
  'back-door': 3,
  'back-window': 3,
  'back-wheel': 4,
  'quarter-panel': 4,
  'tail-light': 5,
  'back-bumper': 5,
};
const _frontal = {'front-bumper', 'grille', 'windshield', 'hood'};
const _posterior = {'back-bumper', 'trunk', 'back-windshield'};

/// Costat del cotxe ("esquerre" o "dret") del punt [x], amb les peces que es veuen.
///
/// Si el morro queda a l'esquerra de la imatge, es veu el costat esquerre. De cara
/// o de cua, la dreta de la imatge és el costat esquerre o el dret.
String? costat(List<Peca> peces, double x) {
  final llocs = [
    for (final p in peces)
      if (_allarg[p.nom] case final a?) (a, p.caixa.centre.$1),
  ];
  if ({for (final (a, _) in llocs) a}.length > 1) {
    final n = llocs.length;
    final ma = llocs.map((l) => l.$1).reduce((a, b) => a + b) / n;
    final mx = llocs.map((l) => l.$2).reduce((a, b) => a + b) / n;
    var suma = 0.0;
    for (final (a, c) in llocs) {
      suma += (a - ma) * (c - mx);
    }
    if (suma != 0) return suma > 0 ? 'esquerre' : 'dret';
  }
  for (final (cares, aLaDreta, aLEsquerra) in [
    (_frontal, 'esquerre', 'dret'),
    (_posterior, 'dret', 'esquerre'),
  ]) {
    final centres = [
      for (final p in peces)
        if (cares.contains(p.nom)) p.caixa.centre.$1,
    ];
    if (centres.isNotEmpty) {
      final mig = centres.reduce((a, b) => a + b) / centres.length;
      return x > mig ? aLaDreta : aLEsquerra;
    }
  }
  return null;
}

/// La peça que cobreix més graella, si en cobreix com a mínim la meitat.
Peca? pecaDelDany(List<Peca> peces) {
  Peca? millor;
  for (final p in peces) {
    if (p.punts < 13) continue;
    if (millor == null ||
        p.punts > millor.punts ||
        (p.punts == millor.punts && p.confianca > millor.confianca)) {
      millor = p;
    }
  }
  return millor;
}

const _vidres = {
  'windshield',
  'back-windshield',
  'front-window',
  'back-window',
};
const _llums = {'headlight', 'tail-light'};
const _senseXapa = {..._vidres, ..._llums, 'grille', 'license-plate'};

/// Cada dany només pot ser on toca: un vidre es trenca, la xapa es ratlla.
///
/// Una caixa gairebé tan ampla com el fotograma no diu on és res, llevat d'un vidre.
bool esPossible(String classe, String peca, Caixa caixa, double ample) =>
    switch (classe) {
      'shattered_glass' => _vidres.contains(peca),
      'broken_lamp' => _llums.contains(peca),
      _ =>
        !_senseXapa.contains(peca) &&
            caixa.w <= llindarDany('amplada_maxima') * ample,
    };

String nomZonaDany(String peca, String? costat) {
  final [nom, forma] = Taules.zonesCotxe[peca]!;
  if (forma.isEmpty || costat == null) return nom;
  return switch (forma) {
    'costat' => '$nom, costat $costat',
    'm' => '$nom $costat',
    _ => '$nom ${costat == 'dret' ? 'dreta' : 'esquerra'}',
  };
}

String nomTipusDany(String classe, String peca) {
  if ((peca == 'front-wheel' || peca == 'back-wheel') &&
      const {'dent', 'scratch', 'crack'}.contains(classe)) {
    return Taules.tipusLlanta;
  }
  return Taules.tipusDany[classe]!;
}

// ---- La llista final ----

class Troballa {
  const Troballa({
    required this.zona,
    required this.tipus,
    required this.confianca,
    required this.segons,
    required this.inici,
    required this.fi,
  });

  final String zona, tipus;
  final double confianca;

  /// Quan s'ha vist al fotograma triat.
  final double segons;
  final double inici, fi;
}

/// El mateix dany vist en una altra passada és una sola fila: la més clara.
List<Troballa> fusiona(List<Troballa> troballes) {
  final ordenades = [...troballes]
    ..sort((a, b) {
      final c = b.confianca.compareTo(a.confianca);
      return c != 0 ? c : a.inici.compareTo(b.inici);
    });
  final surt = <Troballa>[];
  for (final t in ordenades) {
    final repetida = surt.any(
      (s) =>
          s.zona == t.zona &&
          s.tipus == t.tipus &&
          max(s.inici - t.fi, t.inici - s.fi) > llindarDany('salt_fusio_s'),
    );
    if (!repetida) surt.add(t);
  }
  return surt..sort((a, b) {
    final c = a.inici.compareTo(b.inici);
    return c != 0 ? c : a.segons.compareTo(b.segons);
  });
}

/// La més clara de les que cauen al 75 % central, perquè la llista la retalla quadrada.
Vista triaVista(Rastre r, double ample) {
  final centrals = r.vistes.where((v) {
    final x = v.deteccio.caixa.centre.$1;
    return x >= 0.125 * ample && x <= 0.875 * ample;
  }).toList();
  return (centrals.isEmpty ? r.vistes : centrals).reduce(
    (a, b) => b.deteccio.confianca > a.deteccio.confianca ? b : a,
  );
}

/// El tros 4:3 del fotograma, d'ample sencer, amb el dany al mig de l'alçada.
(int, int, int, int) finestra(Caixa caixa, int w, int h) {
  final alt = min(h, (w * 3 / 4).round());
  final y = (caixa.centre.$2 - alt / 2).round();
  return (0, max(0, min(h - alt, y)), w, alt);
}
