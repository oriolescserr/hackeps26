import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/contracte/taules.dart';
import 'package:rodi_vision/danys/analitzador.dart';
import 'package:rodi_vision/danys/detector.dart';
import 'package:rodi_vision/danys/imatge.dart';
import 'package:rodi_vision/danys/lector_video.dart';
import 'package:rodi_vision/danys/regles.dart';

/// Un vídeo de 5 s del qual només es poden llegir els [llegibles] primers fotogrames.
class _Video implements LectorVideo {
  _Video(this.llegibles);

  final int llegibles;
  bool tancat = false;

  @override
  Future<double> obre(String cami) async => 5;

  @override
  Future<Fotograma?> fotograma(double segons) async {
    final i = (segons * Taules.llindarsDanys['fotogrames_per_segon']!).round();
    return i < llegibles ? Fotograma(64, 64, Uint8List(64 * 64 * 4)) : null;
  }

  @override
  Future<void> tanca() async => tancat = true;
}

class _Detector implements DetectorDanys {
  @override
  Future<List<Deteccio>> detecta(Tensor tensor) async => const [];

  @override
  Future<List<Peca>> peces(Tensor tensor, Caixa dany) async => const [];

  @override
  Future<void> tanca() async {}
}

void main() {
  final total = (5 * Taules.llindarsDanys['fotogrames_per_segon']!).floor() + 1;

  test('un vídeo que deixa de llegir-se no és un vídeo sense danys', () async {
    final video = _Video(1);
    await expectLater(
      analitzaVolta('v.mp4', video: video, detector: _Detector()),
      throwsStateError,
    );
    expect(video.tancat, isTrue);
  });

  test('que falti l\'últim fotograma no és cap error', () async {
    final r = await analitzaVolta(
      'v.mp4',
      video: _Video(total - 1),
      detector: _Detector(),
    );
    expect(r!.danys, isEmpty);
  });
}
