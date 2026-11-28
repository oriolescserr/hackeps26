// Nivell 1: del text del flanc a les dades del pneumàtic.
//
// Còpia en Dart de servidor/src/rodi/flanc/regles.py. Les dues passen els casos de
// contracte/casos_flanc.json: si en canvieu una, canvieu l'altra i afegiu-hi el cas.

import '../contracte/model.dart';
import '../contracte/taules.dart';

/// Camps que pot omplir una lectura: mida, càrrega, velocitat, DOT i marca.
const puntuacioMaxima = 5;

// Lletres que l'OCR confon amb xifres. Només es corregeixen on s'espera una xifra.
const _confusions = {
  'O': '0',
  'Q': '0',
  'D': '0',
  'I': '1',
  'L': '1',
  'S': '5',
  'Z': '2',
  'B': '8',
  'G': '6',
};
const _x = '[0-9OQDILSZBG]'; // una xifra, o una lletra que l'OCR hi confon

// 205/55 R16 91V, 225/45ZR17 94W, 215/65 R16C 109/107T...
/// Patró de la mida (205/55 R16 91V...). Públic per a `dubtes.dart`.
final patroMida = RegExp(
  '(?<amplada>$_x{3})\\s*/\\s*(?<perfil>$_x{2})\\s*(?<construccio>Z?R)\\s*'
  '(?<llanta>$_x{2})(?:\\s*C)?'
  '(?:\\s*(?<carrega>$_x{2,3})(?:/$_x{2,3})?\\s*(?<velocitat>[JKLMNPQRSTUHVWY])\\b)?',
);
final _dotRe = RegExp(r'\bD[O0]T\b');
const _pecesDespresDelDot = 5; // DOT + fàbrica + mida + opcional + data
final _quatreXifres = RegExp(r'^\d{4}$');
final _noAlfanumeric = RegExp(r'[^0-9A-Z]');

/// Interpreta el text d'un flanc. Mai falla: el que no troba queda a null i a `avisos`.
DadesFlanc llegeixText(String text, {DateTime? avui}) {
  final dia = avui ?? DateTime.now();
  final t = text
      .toUpperCase()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .join(' ');
  final avisos = <String>[];
  final (mida, carrega, velocitat) = _midaIServei(t, avisos);
  final dot = _dot(t, DateTime.utc(dia.year, dia.month, dia.day));
  if (dot == null) avisos.add("No s'ha trobat la data de fabricació (DOT).");
  return DadesFlanc(
    marca: _marca(t),
    mida: mida,
    carrega: carrega,
    velocitat: velocitat,
    dot: dot,
    extres: _extres(t),
    avisos: avisos,
  );
}

/// Quants camps s'han trobat. Serveix per triar la millor de diverses lectures.
int puntuacio(DadesFlanc d) =>
    [d.mida, d.carrega, d.velocitat, d.dot, d.marca].nonNulls.length;

int _xifres(String text) =>
    int.parse(text.split('').map((c) => _confusions[c] ?? c).join());

/// Rangs reals: amplada acabada en 5, perfil múltiple de 5, llanta de 10 a 24.
bool midaValida(int amplada, int perfil, int llanta) =>
    amplada >= 125 &&
    amplada <= 355 &&
    amplada % 5 == 0 &&
    perfil >= 25 &&
    perfil <= 85 &&
    perfil % 5 == 0 &&
    llanta >= 10 &&
    llanta <= 24;

(Mida?, Carrega?, Velocitat?) _midaIServei(String t, List<String> avisos) {
  (int, Mida?, Carrega?, Velocitat?, RegExpMatch)? millor;
  for (final m in patroMida.allMatches(t)) {
    final amplada = _xifres(m.namedGroup('amplada')!);
    final perfil = _xifres(m.namedGroup('perfil')!);
    final llanta = _xifres(m.namedGroup('llanta')!);
    final mida = midaValida(amplada, perfil, llanta)
        ? Mida(
            amplada: amplada,
            perfil: perfil,
            construccio: m.namedGroup('construccio')!,
            llanta: llanta,
          )
        : null;

    Carrega? carrega;
    final textCarrega = m.namedGroup('carrega');
    if (textCarrega != null) {
      final index = _xifres(textCarrega);
      final kg = Taules.indexCarregaKg[index];
      if (kg != null) carrega = Carrega(index: index, kg: kg);
    }

    Velocitat? velocitat;
    final codi = m.namedGroup('velocitat');
    if (codi != null) {
      final kmh = Taules.indexVelocitatKmh[codi];
      if (kmh != null) velocitat = Velocitat(codi: codi, kmh: kmh);
    }

    final punts =
        (mida != null ? 3 : 0) +
        (carrega != null ? 1 : 0) +
        (velocitat != null ? 1 : 0);
    if (millor == null || punts > millor.$1) {
      millor = (punts, mida, carrega, velocitat, m);
    }
  }

  if (millor == null) {
    avisos.add("No s'ha trobat la mida (com 205/55 R16).");
    return (null, null, null);
  }
  final (_, mida, carrega, velocitat, m) = millor;
  if (mida == null) {
    final llegida =
        '${m.namedGroup('amplada')}/${m.namedGroup('perfil')} '
        '${m.namedGroup('construccio')}${m.namedGroup('llanta')}';
    avisos.add('La mida llegida ($llegida) no és vàlida.');
  }
  return (mida, carrega, velocitat);
}

/// Data de fabricació: les quatre últimes xifres del DOT (setmana i any, 3423).
Dot? _dot(String t, DateTime avui) {
  final m = _dotRe.firstMatch(t);
  final List<String> candidats;
  if (m != null) {
    candidats = t
        .substring(m.end)
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(_pecesDespresDelDot)
        .map(
          (p) => p
              .replaceAll(_noAlfanumeric, '')
              .split('')
              .map((c) => _confusions[c] ?? c)
              .join(),
        )
        .toList();
  } else {
    // Sense la paraula DOT, acceptem un grup solt de quatre xifres.
    candidats = t.split(' ').where(_quatreXifres.hasMatch).toList();
  }
  for (final candidat in candidats.reversed) {
    if (!_quatreXifres.hasMatch(candidat)) continue;
    final dot = _data(
      int.parse(candidat.substring(0, 2)),
      int.parse(candidat.substring(2)),
      avui,
    );
    if (dot != null) return dot;
  }
  return null;
}

Dot? _data(int setmana, int anyCurt, DateTime avui) {
  if (setmana < 1 || setmana > 53) return null;
  final any = 2000 + anyCurt;
  if (any > avui.year) return null;
  final data = DateTime.utc(any).add(Duration(days: 7 * (setmana - 1)));
  final dies = avui.difference(data).inDays;
  if (dies < 0) return null;
  return Dot(setmana: setmana, any: any, edatAnys: (dies / 365.25).floor());
}

int? _posicio(String t, String patro) =>
    RegExp('(?<![A-Z0-9])${RegExp.escape(patro)}(?![A-Z0-9])')
        .firstMatch(t)
        ?.start;

/// La marca que surt primer al text; si no n'hi ha cap, la d'un model conegut.
String? _marca(String t) {
  for (final noms in [
    {for (final marca in Taules.marques) marca: marca},
    Taules.models,
  ]) {
    String? millor;
    int? posicioMillor;
    for (final MapEntry(key: nom, value: marca) in noms.entries) {
      final p = _buscaNom(t, nom);
      if (p != null && (posicioMillor == null || p < posicioMillor)) {
        posicioMillor = p;
        millor = marca;
      }
    }
    if (millor != null) return millor;
  }
  return null;
}

final _paraula = RegExp(r'[A-Z0-9]+');

/// Posició d'una marca o model. Tolera errors d'OCR en noms d'una paraula llarga:
/// una lletra de diferència a partir de 5 lletres, dues a partir de 8.
int? _buscaNom(String t, String nom) {
  final n = nom.toUpperCase();
  final pos = _posicio(t, n);
  if (pos != null || n.length < 5 || _paraula.stringMatch(n) != n) return pos;
  final maxim = n.length >= 8 ? 2 : 1;
  for (final m in _paraula.allMatches(t)) {
    final paraula = m.group(0)!;
    if ((paraula.length - n.length).abs() <= maxim &&
        _distancia(paraula, n) <= maxim) {
      return m.start;
    }
  }
  return null;
}

/// Distància de Levenshtein: lletres a afegir, treure o canviar.
int _distancia(String a, String b) {
  final fila = List<int>.generate(b.length + 1, (j) => j);
  for (var i = 1; i <= a.length; i++) {
    var anterior = fila[0];
    fila[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final actual = fila[j];
      fila[j] = [
        fila[j] + 1,
        fila[j - 1] + 1,
        anterior + (a[i - 1] == b[j - 1] ? 0 : 1),
      ].reduce((x, y) => x < y ? x : y);
      anterior = actual;
    }
  }
  return fila[b.length];
}

List<String> _extres(String t) => [
  for (final MapEntry(:key, :value) in Taules.extres.entries)
    if (value.any((patro) => _posicio(t, patro) != null)) key,
];
