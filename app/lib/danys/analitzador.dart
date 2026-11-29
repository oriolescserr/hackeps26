// La volta de 360°: del vídeo a la llista de danys.
//
// El mateix camí que detecta_danys() del script. No desa res: torna les fotos en
// memòria i qui la crida decideix on van.

import 'dart:isolate';
import 'dart:typed_data';

import '../contracte/taules.dart';
import 'detector.dart';
import 'imatge.dart';
import 'lector_video.dart';
import 'moviment.dart';
import 'regles.dart';

class DanyTrobat {
  const DanyTrobat(this.troballa, this.foto);

  final Troballa troballa;

  /// El fotograma on s'ha vist, retallat i marcat, en JPEG.
  final Uint8List foto;
}

/// Què ha passat amb els rastres, per a les proves.
class Recompte {
  const Recompte({
    this.rastres = 0,
    this.sensePersistencia = 0,
    this.reflexos = 0,
    this.senseZona = 0,
  });

  final int rastres, sensePersistencia, reflexos, senseZona;
}

class ResultatVolta {
  const ResultatVolta(this.danys, this.recompte);

  final List<DanyTrobat> danys;
  final Recompte recompte;
}

/// Torna null si [cancellat] passa a ser cert.
Future<ResultatVolta?> analitzaVolta(
  String cami, {
  required LectorVideo video,
  required DetectorDanys detector,
  void Function(int fets, int total)? progres,
  bool Function()? cancellat,
  void Function(String que, int microsegons)? temps,
}) async {
  final pas = 1 / Taules.llindarsDanys['fotogrames_per_segon']!;
  Future<T> mesura<T>(String que, Future<T> Function() feina) async {
    final rellotge = Stopwatch()..start();
    final surt = await feina();
    temps?.call(que, rellotge.elapsedMicroseconds);
    return surt;
  }

  try {
    final durada = await video.obre(cami);
    final total = (durada / pas).floor() + 1;
    final deteccions = <List<Deteccio>>[];
    final grisos = <Gris>[];
    var ample = 0;
    // Mentre el model mira un fotograma, ja es prepara el següent.
    Future<(int, List<(int, int, int, int)>, List<Tensor>, Gris)?> llegeix(
      int i,
    ) async {
      final f = await mesura('fotograma', () => video.fotograma(i * pas));
      if (f == null) return null;
      final trossos = passades(f.ample, f.alt);
      final (tensors, gris) = await mesura(
        'prepara',
        () => _prepara(f, trossos),
      );
      return (f.ample, trossos, tensors, gris);
    }

    var seguent = llegeix(0);
    for (var i = 0; i < total; i++) {
      progres?.call(i, total);
      final llegit = await seguent;
      if (cancellat?.call() ?? false) break;
      if (llegit == null) {
        // Al final la durada pot passar-se una mica; abans, és que no es llegeix, i
        // callar voldria dir «cap dany» sense haver mirat el vídeo.
        if (i >= total - 2) break;
        throw StateError('No es pot llegir el fotograma $i de $total');
      }
      if (i + 1 < total) seguent = llegeix(i + 1);
      // Si el model falla, aquesta lectura no ha de quedar sense ningú.
      seguent.ignore();
      final (ampleFotograma, trossos, tensors, gris) = llegit;
      ample = ampleFotograma;
      final trobades = <Deteccio>[];
      for (final (n, tros) in trossos.indexed) {
        final noves = await mesura('model', () => detector.detecta(tensors[n]));
        for (final d in noves) {
          trobades.add(
            Deteccio(
              d.classe,
              d.confianca,
              d.caixa.mou((tros.$1.toDouble(), tros.$2.toDouble())),
            ),
          );
        }
      }
      deteccions.add(neteja(trobades));
      grisos.add(gris);
    }
    if (cancellat?.call() ?? false) return null;
    if (grisos.isEmpty) return const ResultatVolta([], Recompte());

    final amplada = ample.toDouble();
    final (rastres, persistents, fixos) = await mesura(
      'seguiment',
      () => _segueix(deteccions, grisos, amplada),
    );

    final salt = (Taules.llindarsDanys['salt_costat_s']! / pas).floor();
    final cache = <int, List<Peca>>{};
    Future<(Fotograma, List<Peca>)?> mira(int i, Caixa caixa) async {
      if (i < 0 || i >= grisos.length) return null;
      final f = await mesura('fotograma', () => video.fotograma(i * pas));
      if (f == null) return null;
      final tensor = await _sencer(f);
      return (f, await mesura('peces', () => detector.peces(tensor, caixa)));
    }

    final trobats = <DanyTrobat>[];
    for (final r in fixos) {
      if (cancellat?.call() ?? false) return null;
      final vista = triaVista(r, amplada);
      final caixa = vista.deteccio.caixa;
      final aqui = await mira(vista.fotograma, caixa);
      if (aqui == null) continue;
      final (f, peces) = aqui;
      final peca = pecaDelDany(peces);
      if (peca == null || !esPossible(r.classe, peca.nom, caixa, amplada)) {
        continue;
      }
      final x = caixa.centre.$1;
      var lloc = costat(peces, x);
      for (var d = 1; d <= salt && lloc == null; d++) {
        for (final i in [vista.fotograma - d, vista.fotograma + d]) {
          if (lloc != null) break;
          cache[i] ??= (await mira(i, const Caixa(0, 0, 1, 1)))?.$2 ?? const [];
          lloc = costat(cache[i]!, x);
        }
      }
      final foto = await _foto(f, caixa);
      trobats.add(
        DanyTrobat(
          Troballa(
            zona: nomZonaDany(peca.nom, lloc),
            tipus: nomTipusDany(r.classe, peca.nom),
            confianca: r.confianca,
            segons: vista.fotograma * pas,
            inici: r.vistes.first.fotograma * pas,
            fi: r.vistes.last.fotograma * pas,
          ),
          foto,
        ),
      );
    }
    final bones = fusiona([for (final t in trobats) t.troballa]);
    return ResultatVolta(
      [for (final t in bones) trobats.firstWhere((x) => x.troballa == t)],
      Recompte(
        rastres: rastres,
        sensePersistencia: rastres - persistents,
        reflexos: persistents - fixos.length,
        senseZona: fixos.length - trobats.length,
      ),
    );
  } finally {
    await video.tanca();
  }
}

// A part, perquè el que s'envia a l'altre fil sigui només això.

Future<(List<Tensor>, Gris)> _prepara(
  Fotograma f,
  List<(int, int, int, int)> trossos,
) => Isolate.run(() => ([for (final t in trossos) prepara(f, t)], enGris(f)));

Future<Tensor> _sencer(Fotograma f) =>
    Isolate.run(() => prepara(f, (0, 0, f.ample, f.alt)));

Future<Uint8List> _foto(Fotograma f, Caixa caixa) =>
    Isolate.run(() => fotoMarcada(f, caixa));

Future<(int, int, List<Rastre>)> _segueix(
  List<List<Deteccio>> deteccions,
  List<Gris> grisos,
  double ample,
) => Isolate.run(() {
  final escala = ample / Gris.ample;
  final rastres = segueix(
    deteccions,
    ample,
    (i, j, caixa) => mouPeca(grisos[i], grisos[j], caixa, escala),
  );
  final persistents = rastres.where(persisteix).toList();
  final fixos = [
    for (final r in persistents)
      if (!esReflex(r, ample)) r,
  ];
  return (rastres.length, persistents.length, fixos);
});
