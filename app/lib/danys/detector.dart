// Els models ONNX de la volta de 360°. Tot es calcula dins del mòbil.

import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'package:path_provider/path_provider.dart';

import '../contracte/taules.dart';
import 'imatge.dart';
import 'regles.dart';

abstract interface class DetectorDanys {
  /// Les deteccions d'un tros del fotograma, en píxels del tros.
  Future<List<Deteccio>> detecta(Tensor tensor);

  /// Les peces que es veuen, i quants punts de [dany] hi cauen.
  Future<List<Peca>> peces(Tensor tensor, Caixa dany);

  Future<void> tanca();
}

const sha256Models = {
  'model_quant.onnx':
      '8ce4fd14a2bdfde54dda0aab3ebc1f8b58e23ce1f5d6429337e4675338b4e75c',
  'peces_quant.onnx':
      '7470f2a68ed26c25c58c5d3307be976baf478b180ab3601599dbcbe10fb9b6bb',
};

class DetectorOnnx implements DetectorDanys {
  DetectorOnnx._(this._danys, this._peces);

  final OrtSession _danys, _peces;

  static Future<DetectorOnnx> obre() async => DetectorOnnx._(
    await _sessio('model_quant.onnx'),
    await _sessio('peces_quant.onnx'),
  );

  static Future<OrtSession> _sessio(String nom) async {
    final sha = sha256Models[nom]!;
    final dades = await rootBundle.load('assets/models/$nom');
    final bytes = dades.buffer.asUint8List(
      dades.offsetInBytes,
      dades.lengthInBytes,
    );
    final arrel = await getApplicationSupportDirectory();
    final fitxer = File('${arrel.path}/models/${sha.substring(0, 8)}_$nom');
    await Isolate.run(() {
      if ('${sha256.convert(bytes)}' != sha) {
        throw StateError('$nom no és el fitxer esperat');
      }
      if (fitxer.existsSync() && fitxer.lengthSync() == bytes.length) return;
      fitxer.parent.createSync(recursive: true);
      final parcial = File('${fitxer.path}.tmp')..writeAsBytesSync(bytes);
      parcial.renameSync(fitxer.path);
    });
    return OnnxRuntime().createSession(
      fitxer.path,
      options: OrtSessionOptions(
        // El més ràpid a l'A142: dos nuclis grans (567 ms; amb quatre fils, 677).
        intraOpNumThreads: 2,
        providers: [OrtProvider.CPU],
      ),
    );
  }

  Future<List<Float32List>> _executa(OrtSession sessio, Tensor t) async {
    final entrada = await OrtValue.fromList(t.dades, [1, 3, 640, 640]);
    try {
      final surt = await sessio.run({'images': entrada});
      final llistes = <Float32List>[];
      for (final nom in sessio.outputNames) {
        final valor = surt[nom]!;
        final dades = await valor.asFlattenedList();
        llistes.add(
          dades is Float32List
              ? dades
              : Float32List.fromList(dades.cast<double>()),
        );
        await valor.dispose();
      }
      return llistes;
    } finally {
      await entrada.dispose();
    }
  }

  @override
  Future<List<Deteccio>> detecta(Tensor tensor) async {
    final [p] = await _executa(_danys, tensor);
    return deteccionsDe(p, tensor);
  }

  @override
  Future<List<Peca>> peces(Tensor tensor, Caixa dany) async {
    final [p, protos] = await _executa(_peces, tensor);
    return pecesDe(p, protos, tensor, dany);
  }

  /// La nota més alta de cada classe: serveix per comparar-se amb el script.
  Future<List<double>> notesMaximes(Tensor tensor) async {
    final [p] = await _executa(_danys, tensor);
    final files = 4 + Taules.classesDany.length, n = p.length ~/ files;
    return [
      for (var c = 4; c < files; c++)
        p.sublist(c * n, (c + 1) * n).reduce((a, b) => a > b ? a : b),
    ];
  }

  @override
  Future<void> tanca() async {
    await _danys.close();
    await _peces.close();
  }
}

/// De la sortida [1, 10, N] del model a deteccions.
List<Deteccio> deteccionsDe(Float32List p, Tensor t) {
  final n = p.length ~/ (4 + Taules.classesDany.length);
  final surt = <Deteccio>[];
  for (final (c, nom) in Taules.classesDany.indexed) {
    final minim = llindarClasse(nom);
    if (minim == null) continue;
    for (var i = 0; i < n; i++) {
      final nota = p[(4 + c) * n + i];
      if (nota < minim) continue;
      surt.add(
        Deteccio(
          nom,
          nota,
          t.caixa(p[i], p[n + i], p[2 * n + i], p[3 * n + i]),
        ),
      );
    }
  }
  return surt;
}

/// De les sortides [1, 57, N] i [1, 32, 160, 160] a peces del cotxe.
List<Peca> pecesDe(Float32List p, Float32List protos, Tensor t, Caixa dany) {
  final noms = Taules.pecesCotxe;
  final n = p.length ~/ (4 + noms.length + 32);
  final candidats = <(double, int, int)>[];
  for (var i = 0; i < n; i++) {
    var nota = 0.0, classe = 0;
    for (var c = 0; c < noms.length; c++) {
      final v = p[(4 + c) * n + i];
      if (v > nota) (nota, classe) = (v, c);
    }
    if (nota >= llindarDany('confianca_peca')) candidats.add((nota, i, classe));
  }
  candidats.sort((a, b) => b.$1.compareTo(a.$1));
  final punts = [
    for (var a = 0; a < 5; a++)
      for (var b = 0; b < 5; b++)
        (
          (dany.x + dany.w * (2 * a + 1) / 10) * t.k + t.dx,
          (dany.y + dany.h * (2 * b + 1) / 10) * t.k + t.dy,
        ),
  ];
  final triades = <Caixa>[];
  final surt = <Peca>[];
  for (final (nota, i, classe) in candidats) {
    final w = p[2 * n + i], h = p[3 * n + i];
    final c = Caixa(p[i] - w / 2, p[n + i] - h / 2, w, h);
    if (triades.any((x) => c.iou(x) > llindarDany('iou'))) continue;
    triades.add(c);
    var dins = 0;
    for (final (px, py) in punts) {
      if (px < c.x || px > c.x + c.w || py < c.y || py > c.y + c.h) continue;
      final mx = (px ~/ 4).clamp(0, 159), my = (py ~/ 4).clamp(0, 159);
      var suma = 0.0;
      for (var m = 0; m < 32; m++) {
        suma +=
            p[(4 + noms.length + m) * n + i] *
            protos[(m * 160 + my) * 160 + mx];
      }
      if (suma > 0) dins++;
    }
    surt.add(Peca(noms[classe], nota, t.caixa(p[i], p[n + i], w, h), dins));
  }
  return surt;
}
