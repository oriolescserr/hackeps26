// Desa a ../resultats/danys-a142 el que torna la prova del mòbil.

import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  timeout: const Duration(hours: 3),
  responseDataCallback: (dades) async {
    final arrel = Directory('../resultats/danys-a142')
      ..createSync(recursive: true);
    for (final MapEntry(:key, :value) in (dades ?? {}).entries) {
      if (!key.contains('#')) continue;
      final carpeta = Directory('${arrel.path}/${key.split('#').first}')
        ..createSync();
      final fotos = [
        for (final d in (value as Map)['danys'] as List)
          if ((d as Map).remove('jpeg') case final String jpeg)
            (d['foto'] as String, jpeg),
      ];
      if (key.endsWith('#1')) {
        for (final f in carpeta.listSync().whereType<File>()) {
          if (f.path.endsWith('.jpg')) f.deleteSync();
        }
      }
      for (final (nom, jpeg) in fotos) {
        File('${carpeta.path}/$nom').writeAsBytesSync(base64Decode(jpeg));
      }
    }
    File('${arrel.path}/resultat.json').writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(dades)}\n',
    );
  },
);
