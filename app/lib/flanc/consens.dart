// Combina les lectures de diverses fotos (i versions de cada foto) per votació.
//
// Cada camp es decideix per separat: guanya el valor que surt a més fotos. Una foto
// compta un sol vot per valor encara que el llegeixin diverses versions seves.

import '../contracte/model.dart';

/// `lectures[f][v]` és la lectura de la versió `v` de la foto `f`.
DadesFlanc combina(List<List<DadesFlanc>> lectures) {
  T? guanyador<T>(T? Function(DadesFlanc) treu, String Function(T) clau) {
    final perClau = <String, ({T valor, int fotos, int total})>{};
    for (final foto in lectures) {
      final vistes = <String>{};
      for (final lectura in foto) {
        final valor = treu(lectura);
        if (valor == null) continue;
        final k = clau(valor);
        final abans = perClau[k];
        final nouAFoto = vistes.add(k);
        perClau[k] = (
          valor: abans?.valor ?? valor,
          fotos: (abans?.fotos ?? 0) + (nouAFoto ? 1 : 0),
          total: (abans?.total ?? 0) + 1,
        );
      }
    }
    if (perClau.isEmpty) return null;
    final millor = perClau.values.reduce(
      (a, b) => b.fotos > a.fotos || (b.fotos == a.fotos && b.total > a.total)
          ? b
          : a,
    );
    return millor.valor;
  }

  final mida = guanyador((d) => d.mida, (m) => m.toString());
  final carrega = guanyador((d) => d.carrega, (c) => '${c.index}');
  final velocitat = guanyador((d) => d.velocitat, (v) => v.codi);
  final dot = guanyador((d) => d.dot, (d) => d.codi);
  final marca = guanyador((d) => d.marca, (m) => m);
  final extres = <String>{
    for (final foto in lectures)
      for (final lectura in foto) ...lectura.extres,
  }.toList();

  return DadesFlanc(
    marca: marca,
    mida: mida,
    carrega: carrega,
    velocitat: velocitat,
    dot: dot,
    extres: extres,
    avisos: [
      if (mida == null) "No s'ha trobat la mida (com 205/55 R16).",
      if (dot == null) "No s'ha trobat la data de fabricació (DOT).",
    ],
  );
}
