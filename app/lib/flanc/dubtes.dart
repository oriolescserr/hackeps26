// Lletres que l'OCR posa on hi ha d'anar una xifra i que poden ser més d'una xifra.
//
// Al flanc, el 6 en relleu surt sovint com una S, i les regles la tradueixen per 5.
// Aquí es proven totes les opcions i es tornen les mides vàlides, perquè el
// recepcionista triï la bona amb un toc.

import '../contracte/taules.dart';
import 'regles.dart';

/// Xifres possibles de cada lletra dubtosa.
const lletresDubtoses = {
  'S': ['5', '6'],
  'G': ['6', '5'],
  'B': ['8', '6'],
};

/// Altres lletres que l'OCR confon, amb una sola xifra possible.
const _segures = {'O': '0', 'Q': '0', 'D': '0', 'I': '1', 'L': '1', 'Z': '2'};

/// Totes les mides vàlides que poden sortir dels textos d'un mateix pneumàtic, com
/// "205/55 R16". Si alguna lectura té una xifra real en una posició, es fa servir
/// aquella xifra; les lletres dubtoses només obren opcions on cap lectura no ho aclareix.
Set<String> midesPossibles(Iterable<String> textos) {
  // Caràcters vistos a cada posició de cada grup (amplada, perfil, llanta).
  final vistos = <String, List<Set<String>>>{};
  final construccions = <String>{};
  for (final text in textos) {
    final t = text.toUpperCase().split(RegExp(r'\s+')).join(' ');
    for (final m in patroMida.allMatches(t)) {
      construccions.add(m.namedGroup('construccio')!);
      for (final grup in const ['amplada', 'perfil', 'llanta']) {
        final chars = m.namedGroup(grup)!.split('');
        final posicions = vistos.putIfAbsent(
          grup,
          () => [for (final _ in chars) <String>{}],
        );
        if (posicions.length != chars.length) continue;
        for (final (i, c) in chars.indexed) {
          posicions[i].add(_segures[c] ?? c);
        }
      }
    }
  }
  if (vistos.length < 3) return {};
  final mides = <String>{};
  for (final amplada in _opcions(vistos['amplada']!)) {
    for (final perfil in _opcions(vistos['perfil']!)) {
      for (final llanta in _opcions(vistos['llanta']!)) {
        if (!midaValida(amplada, perfil, llanta)) continue;
        for (final c in construccions) {
          mides.add('$amplada/$perfil $c$llanta');
        }
      }
    }
  }
  return mides;
}

List<int> _opcions(List<Set<String>> posicions) {
  var parcials = [''];
  for (final vistos in posicions) {
    final xifres = vistos.where((c) => int.tryParse(c) != null).toSet();
    final opcions = xifres.isNotEmpty
        ? xifres
        : {for (final c in vistos) ...?lletresDubtoses[c]};
    parcials = [
      for (final p in parcials)
        for (final x in opcions) '$p$x',
    ];
  }
  return [for (final p in parcials) ?int.tryParse(p)];
}

// Amplada i perfil seguits d'una R, o separats per una barra: "2D5S5R5", "2D5/SSRS".
final _parcial = RegExp(
  '(?<amplada>$_x{3})\\s*(?:/\\s*(?<perfil>$_x{2})|(?<perfil2>$_x{2})(?=\\s*Z?R))',
);
const _x = '[0-9OQDILSZBG]';

/// Quan la llanta no s'ha pogut llegir: les mides habituals amb l'amplada i el
/// perfil que sí que s'han llegit, perquè el recepcionista només triï la llanta.
List<String> midesPerAmpladaIPerfil(Iterable<String> textos) {
  final amplades = <Set<String>>[for (var i = 0; i < 3; i++) <String>{}];
  final perfils = <Set<String>>[for (var i = 0; i < 2; i++) <String>{}];
  for (final text in textos) {
    for (final m in _parcial.allMatches(text.toUpperCase())) {
      final amplada = m.namedGroup('amplada')!;
      final perfil = m.namedGroup('perfil') ?? m.namedGroup('perfil2')!;
      for (var i = 0; i < 3; i++) {
        amplades[i].add(_segures[amplada[i]] ?? amplada[i]);
      }
      for (var i = 0; i < 2; i++) {
        perfils[i].add(_segures[perfil[i]] ?? perfil[i]);
      }
    }
  }
  if (amplades.first.isEmpty) return const [];
  final prefixos = {
    for (final a in _opcions(amplades))
      for (final p in _opcions(perfils)) '$a/$p ',
  };
  // En l'ordre de les lectures més probables (la S, primer com a 5).
  return [
    for (final prefix in prefixos)
      for (final mida in Taules.midesHabituals)
        if (mida.startsWith(prefix)) mida,
  ];
}
