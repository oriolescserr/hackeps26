import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

const _canal = MethodChannel('rodi/baixades');

/// Deixa triar on es desa un fitxer i torna el nom que se li ha posat, o null si
/// s'ha deixat estar. Fora del mòbil va a la carpeta de l'app.
Future<String?> desaTriant(String nom, String mime, Uint8List bytes) async {
  if (Platform.isAndroid || Platform.isIOS) {
    return _canal.invokeMethod<String>('desa', {
      'nom': nom,
      'mime': mime,
      'bytes': bytes,
    });
  }
  final dir =
      await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
  final fitxer = File('${dir.path}/$nom');
  await fitxer.writeAsBytes(bytes);
  return fitxer.path;
}
