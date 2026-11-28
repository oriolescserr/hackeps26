import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Copia la foto a files/fotos i torna el camí de la còpia.
Future<String> copiaFoto(String cami, String nom) async {
  final dir = await getApplicationSupportDirectory();
  final desti = Directory('${dir.path}/fotos')..createSync(recursive: true);
  final fitxer = File('${desti.path}/$nom');
  await File(cami).copy(fitxer.path);
  return fitxer.path;
}

/// Desa una còpia de les fotos i franges a la carpeta interna de l'app
/// (files/fotos). Amb la versió de depuració es poden baixar per millorar la
/// lectura: `adb exec-out run-as cat.rodi.rodi_vision cat files/fotos/<nom>`.
/// Si no es pot, no passa res.
Future<void> arxivaFoto(String cami, String nom) async {
  try {
    await copiaFoto(cami, nom);
  } on Exception catch (e) {
    debugPrint("No s'ha pogut arxivar $cami: $e");
  }
}
