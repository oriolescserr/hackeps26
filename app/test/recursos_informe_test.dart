// El PDF sencer, amb la lletra, el logotip i les fotos del mòbil.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rodi_vision/contracte/model.dart';
import 'package:rodi_vision/dades/fotos_locals.dart';
import 'package:rodi_vision/dades/recursos_informe.dart';
import 'package:rodi_vision/informe/regles.dart';

void main() {
  final missatger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;

  testWidgets('el PDF surt amb fotos bones, grans, trencades i perdudes', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final arrel = Directory.systemTemp.createTempSync('informe');
      addTearDown(() => arrel.deleteSync(recursive: true));
      missatger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => arrel.path,
      );
      String foto(String nom, List<int> bytes) =>
          (File('${arrel.path}/$nom')..writeAsBytesSync(bytes)).path;
      List<int> jpeg(int ample) =>
          img.encodeJpg(img.Image(width: ample, height: 100));

      Vehicle vehicle(List<String> fotos) => Vehicle(
        id: 'v1',
        matricula: '1234KLM',
        pneumatics: const {
          Posicio.de: Pneumatic(profunditatMm: Profunditat(centre: 1.2)),
        },
        danys: [
          for (final f in fotos) Dany(zona: 'Capó', tipus: 'Cop', foto: f),
        ],
      );
      Future<Uint8List> pdf(List<String> fotos) {
        final v = vehicle(fotos);
        return fesInformePdf(v, generaInforme(v));
      }

      final sense = await pdf(const []);
      expect(String.fromCharCodes(sense.take(5)), '%PDF-');

      await (await FotosLocals.obre()).desaRoda(
        'v1',
        Posicio.de,
        flanc: [foto('flanc', jpeg(200))],
      );
      final amb = await pdf([
        foto('bona.jpg', jpeg(200)),
        foto('gran.png', img.encodePng(img.Image(width: 3000, height: 50))),
        foto('trencada.jpg', [1, 2, 3, 4]),
        '${arrel.path}/no-hi-es.jpg',
      ]);
      expect(String.fromCharCodes(amb.take(5)), '%PDF-');
      expect(amb.length, greaterThan(sense.length));
    });
  });
}
