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

/// La mateixa ratllada als fotogrames [on] (amb dues passades per fotograma).
class _Ratllada implements DetectorDanys {
  _Ratllada(this.on, {this.peca = 'hood'});

  final Set<int> on;
  final String peca;
  int _crides = 0;

  @override
  Future<List<Deteccio>> detecta(Tensor tensor) async => [
    if (on.contains(_crides++ ~/ 2))
      const Deteccio('scratch', .6, Caixa(20, 20, 10, 10)),
  ];

  @override
  Future<List<Peca>> peces(Tensor tensor, Caixa dany) async => [
    Peca(peca, .9, const Caixa(0, 0, 64, 64), 25),
  ];

  @override
  Future<void> tanca() async {}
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

  test(
    'un dany vist en dos fotogrames surt amb zona, instant i foto',
    () async {
      final video = _Video(total);
      final avanc = <int>[];
      final r = await analitzaVolta(
        'v.mp4',
        video: video,
        detector: _Ratllada({1, 2}),
        progres: (fets, de) {
          expect(de, total);
          avanc.add(fets);
        },
      );
      final d = r!.danys.single;
      expect((d.troballa.zona, d.troballa.tipus), ('Capó', 'Ratllada'));
      expect(
        d.troballa.segons,
        closeTo(1 / Taules.llindarsDanys['fotogrames_per_segon']!, 1e-9),
      );
      expect(d.foto.take(2), [0xFF, 0xD8]); // un JPEG
      expect(avanc, [for (var i = 0; i < total; i++) i]);
      expect(video.tancat, isTrue);
    },
  );

  test(
    'un sol fotograma, o una ratllada en un vidre, no són cap dany',
    () async {
      for (final detector in [
        _Ratllada({1}),
        _Ratllada({1, 2}, peca: 'windshield'),
      ]) {
        final r = await analitzaVolta(
          'v.mp4',
          video: _Video(total),
          detector: detector,
        );
        expect(r!.danys, isEmpty);
      }
    },
  );

  test('cancel·lar torna null i tanca el vídeo', () async {
    final video = _Video(total);
    var fets = 0;
    final r = await analitzaVolta(
      'v.mp4',
      video: video,
      detector: _Detector(),
      progres: (i, _) => fets = i,
      cancellat: () => fets >= 2,
    );
    expect(r, isNull);
    expect(video.tancat, isTrue);
  });
}
