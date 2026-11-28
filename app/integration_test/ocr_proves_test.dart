// Banc de proves de l'OCR al mòbil real (ML Kit no funciona a l'ordinador).
//
//   python3 integration_test/genera_imatges.py <carpeta amb fotos>
//   flutter test integration_test/ocr_proves_test.dart -d <mòbil>
//
// Escriu, per a cada imatge i versió, els camps trobats i el text llegit.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:rodi_vision/flanc/lector_text.dart';
import 'package:rodi_vision/flanc/preparador_imatge.dart';
import 'package:rodi_vision/flanc/regles.dart';

import 'imatges.g.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ML Kit sobre les imatges de proves', (_) async {
    final dir = Directory.systemTemp.createTempSync('proves');
    final lector = LectorTextMlKit();
    final preparador = PreparadorImatgeReal();
    for (final MapEntry(key: nom, value: dades) in imatges.entries) {
      final cami = '${dir.path}/$nom';
      File(cami).writeAsBytesSync(base64Decode(dades));
      // Les franges (nom amb "linia") es llegeixen com a l'app: només escales i girs.
      final versions = nom.contains('linia')
          ? await preparador.variantsFranja(cami)
          : await preparador.variants(cami);
      for (final (i, versio) in versions.indexed) {
        final text = await lector.llegeix(versio);
        final lectura = llegeixText(text);
        // ignore: avoid_print
        print(
          'PROVA $nom v${i + 1} [${puntuacio(lectura)}] '
          '${lectura.textCanonic} | ${text.replaceAll('\n', ' / ')}',
        );
      }
    }
    await lector.tanca();
  });
}
