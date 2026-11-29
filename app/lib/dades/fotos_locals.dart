// Les fotos que van a l'informe: es queden al mòbil, a files/fotos, i no surten
// del JSON del contracte. El nom del fitxer diu de quin vehicle, roda i part són.
//
//   informe_<vehicle>_<DE>_flanc<n>.jpg
//   informe_<vehicle>_<DE>_moneda_<zona>.jpg  (amb el cercle i la goma dibuixats)
//
// Les dels danys ja tenen el camí al contracte (`Dany.foto`).

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../contracte/model.dart';

/// El vehicle amb les fotos dels danys a [carpeta]. A iOS la carpeta de l'app canvia
/// de lloc a cada actualització, i el camí desat deixa de valer.
Vehicle ambFotosA(Vehicle v, String carpeta) => Vehicle(
  id: v.id,
  matricula: v.matricula,
  creat: v.creat,
  actualitzat: v.actualitzat,
  pneumatics: v.pneumatics,
  danys: [
    for (final d in v.danys)
      Dany(
        zona: d.zona,
        tipus: d.tipus,
        origen: d.origen,
        confianca: d.confianca,
        foto: switch (d.foto) {
          null => null,
          final cami => '$carpeta/${cami.split('/').last}',
        },
      ),
  ],
);

class FotosLocals {
  const FotosLocals(this.dir);

  final Directory dir;

  static Future<FotosLocals> obre() async {
    final arrel = await getApplicationSupportDirectory();
    return FotosLocals(
      Directory('${arrel.path}/fotos')..createSync(recursive: true),
    );
  }

  String _prefix(String vehicleId, Posicio p) =>
      'informe_${vehicleId}_${p.codi}_';

  /// Desa les fotos d'una roda. [flanc] substitueix les d'abans si n'hi ha de
  /// noves. Per a cada zona de [moneda], un camí la desa i null l'esborra (la
  /// fondària s'ha escrit a mà); les zones que no hi surten no es toquen.
  Future<void> desaRoda(
    String vehicleId,
    Posicio posicio, {
    List<String> flanc = const [],
    Map<Zona, String?> moneda = const {},
  }) async {
    final prefix = _prefix(vehicleId, posicio);
    try {
      if (flanc.isNotEmpty) {
        for (final f in dir.listSync().whereType<File>()) {
          if (_nom(f).startsWith('${prefix}flanc')) f.deleteSync();
        }
        for (final (i, cami) in flanc.indexed) {
          await File(cami).copy('${dir.path}/${prefix}flanc${i + 1}.jpg');
        }
      }
      for (final MapEntry(key: zona, value: cami) in moneda.entries) {
        final desti = File('${dir.path}/${prefix}moneda_${zona.name}.jpg');
        if (cami == null) {
          if (desti.existsSync()) desti.deleteSync();
        } else if (cami != desti.path) {
          await File(cami).copy(desti.path);
        }
      }
    } on FileSystemException catch (e) {
      // L'informe sortirà sense aquesta foto; les dades ja s'han desat.
      debugPrint('No s\'han pogut desar les fotos de la roda: $e');
    }
  }

  /// Els camins de les fotos de cada roda d'un vehicle.
  ({Map<Posicio, List<String>> flanc, Map<Posicio, Map<Zona, String>> moneda})
  de(String vehicleId) {
    final flanc = <Posicio, List<String>>{};
    final moneda = <Posicio, Map<Zona, String>>{};
    final fitxers = dir.existsSync()
        ? (dir.listSync().whereType<File>().toList()
            ..sort((a, b) => a.path.compareTo(b.path)))
        : const <File>[];
    for (final p in Posicio.values) {
      final prefix = _prefix(vehicleId, p);
      for (final f in fitxers) {
        final nom = _nom(f);
        if (!nom.startsWith(prefix)) continue;
        final resta = nom.substring(prefix.length);
        if (resta.startsWith('flanc')) {
          (flanc[p] ??= []).add(f.path);
        } else if (resta.startsWith('moneda_')) {
          final zona = Zona.values.where(
            (z) => resta == 'moneda_${z.name}.jpg',
          );
          if (zona.isNotEmpty) (moneda[p] ??= {})[zona.first] = f.path;
        }
      }
    }
    return (flanc: flanc, moneda: moneda);
  }

  static String _nom(File f) => f.uri.pathSegments.last;
}
