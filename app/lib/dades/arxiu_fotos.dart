import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// La carpeta de les fotos de l'app.
Future<Directory> carpetaFotos() async {
  final dir = await getApplicationSupportDirectory();
  return Directory('${dir.path}/fotos');
}

/// Copia la foto a files/fotos i torna el camí de la còpia.
Future<String> copiaFoto(String cami, String nom) async {
  final dir = await getApplicationSupportDirectory();
  final desti = Directory('${dir.path}/fotos')..createSync(recursive: true);
  final fitxer = File('${desti.path}/$nom');
  await File(cami).copy(fitxer.path);
  return fitxer.path;
}

/// Desa uns bytes a files/fotos i torna el camí.
Future<String> desaFoto(Uint8List bytes, String nom) async {
  final dir = await getApplicationSupportDirectory();
  final desti = Directory('${dir.path}/fotos')..createSync(recursive: true);
  final fitxer = File('${desti.path}/$nom');
  await fitxer.writeAsBytes(bytes);
  return fitxer.path;
}

/// Esborra les fotos d'un vehicle: totes porten el seu id al nom.
Future<void> esborraFotosVehicle(String vehicleId) async {
  try {
    final arrel = await getApplicationSupportDirectory();
    final dir = Directory('${arrel.path}/fotos');
    if (!dir.existsSync()) return;
    for (final f in dir.listSync().whereType<File>()) {
      if (f.uri.pathSegments.last.contains(vehicleId)) f.deleteSync();
    }
  } on Exception catch (e) {
    debugPrint("No s'han pogut esborrar les fotos de $vehicleId: $e");
  }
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
