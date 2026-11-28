import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Desa una còpia de les fotos i franges a la carpeta interna de l'app
/// (files/fotos). Amb la versió de depuració es poden baixar per millorar la
/// lectura: `adb exec-out run-as cat.rodi.rodi_vision cat files/fotos/<nom>`.
/// Si no es pot, no passa res.
Future<void> arxivaFoto(String cami, String nom) async {
  try {
    final dir = await getApplicationSupportDirectory();
    final desti = Directory('${dir.path}/fotos')..createSync(recursive: true);
    await File(cami).copy('${desti.path}/$nom');
  } on Exception catch (e) {
    debugPrint("No s'ha pogut arxivar $cami: $e");
  }
}
