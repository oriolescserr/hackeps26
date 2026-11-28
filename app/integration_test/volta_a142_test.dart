// La volta de 360° al mòbil real, amb el codi i els models de l'app.
//
//   make proves-a142
//
// Llegeix els vídeos de /data/local/tmp/rodi-proves i torna, per a cada un, els
// danys en el mateix JSON que el script, les fotos i els temps.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:rodi_vision/danys/analitzador.dart';
import 'package:rodi_vision/danys/detector.dart';
import 'package:rodi_vision/danys/imatge.dart';
import 'package:rodi_vision/danys/lector_video.dart';

const _dir = '/data/local/tmp/rodi-proves';
const _noms = String.fromEnvironment(
  'VIDEOS',
  defaultValue: 'angel,bea,elisenda,jordi,sergi',
);
const _voltes = int.fromEnvironment('VOLTES', defaultValue: 1);

Map<String, num> _resum(List<int> us) {
  if (us.isEmpty) return {'n': 0};
  final o = [...us]..sort();
  num ms(int i) => (o[i] / 100).round() / 10;
  return {
    'n': o.length,
    'mediana_ms': ms(o.length ~/ 2),
    'p95_ms': ms((o.length * 0.95).floor().clamp(0, o.length - 1)),
  };
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('la volta de 360° al mòbil', (_) async {
    final rellotge = Stopwatch()..start();
    final detector = await DetectorOnnx.obre();
    final carrega = rellotge.elapsedMilliseconds;

    // La mateixa entrada que el script, per comparar els dos motors.
    final rampa = Fotograma(
      640,
      640,
      Uint8List.fromList([
        for (var y = 0; y < 640; y++)
          for (var x = 0; x < 640; x++) ...[
            (x * 7 + y * 3) % 256,
            (x * 2 + y * 5) % 256,
            (x * y ~/ 16) % 256,
            255,
          ],
      ]),
    );
    final paritat = await detector.notesMaximes(
      prepara(rampa, (0, 0, 640, 640)),
    );

    final surt = <String, Object?>{
      'carrega_models_ms': carrega,
      'paritat': paritat,
    };
    binding.reportData = surt;
    final copies = Directory.systemTemp.createTempSync('volta');
    for (var volta = 1; volta <= _voltes; volta++) {
      for (final nom in _noms.split(',')) {
        final temps = <String, List<int>>{};
        // El sistema de vídeo no pot llegir /data/local/tmp: se'n fa una còpia.
        final cami = '${copies.path}/$nom.mp4';
        if (!File(cami).existsSync()) File('$_dir/$nom.mp4').copySync(cami);
        final video = LectorVideoAndroid();
        await video.obre(cami);
        final f = (await video.fotograma(0))!;
        rellotge.reset();
        final r = (await analitzaVolta(
          cami,
          video: video,
          detector: detector,
          temps: (que, us) => (temps[que] ??= []).add(us),
        ))!;
        final c = r.recompte;
        final fitxa = {
          'mida': [f.ample, f.alt],
          'total_s': rellotge.elapsedMilliseconds / 1000,
          'rss_max_mb': ProcessInfo.maxRss ~/ (1 << 20),
          'temps': {
            for (final MapEntry(:key, :value) in temps.entries)
              key: _resum(value),
          },
          'recompte': {
            'rastres': c.rastres,
            'sense_persistencia': c.sensePersistencia,
            'reflexos': c.reflexos,
            'sense_zona': c.senseZona,
          },
          'danys': [
            for (final (i, d) in r.danys.indexed)
              {
                'zona': d.troballa.zona,
                'tipus': d.troballa.tipus,
                'origen': 'detector',
                'confianca': d.troballa.confianca,
                'foto':
                    'dany_${'${i + 1}'.padLeft(2, '0')}'
                    '_t${d.troballa.segons.toStringAsFixed(1).padLeft(5, '0')}.jpg',
                if (volta == 1) 'jpeg': base64Encode(d.foto),
              },
          ],
        };
        surt['$nom#$volta'] = fitxa;
        // ignore: avoid_print
        print('FET $nom#$volta ${fitxa['total_s']} s');
      }
    }
    await detector.tanca();
  }, timeout: const Timeout(Duration(hours: 3)));
}
