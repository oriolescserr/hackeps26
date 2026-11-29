import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

const _canal = MethodChannel('rodi/baixades');

/// Desa un fitxer on l'usuari el pot trobar i torna on ha quedat. A Android és la
/// carpeta Baixades; on no es pot, la carpeta de l'app.
Future<String> desaBaixada(String nom, String mime, Uint8List bytes) async {
  if (Platform.isAndroid) {
    final cami = await _canal.invokeMethod<String>('desa', {
      'nom': nom,
      'mime': mime,
      'bytes': bytes,
    });
    if (cami != null) return cami;
  }
  final dir =
      await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
  final fitxer = File('${dir.path}/$nom');
  await fitxer.writeAsBytes(bytes);
  return fitxer.path;
}
