// Llegeix el que necessita el PDF (lletra, logotip i fotos del mòbil) i el fa.

import 'dart:io';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

import '../contracte/model.dart';
import '../informe/pdf.dart';
import 'fotos_locals.dart';

/// El logotip de l'informe. Si `logo-vision.png` no es pot carregar, el de Rodi:
/// tots dos van sobre la banda de carbó perquè tenen lletres blanques.
Future<Uint8List> logoInforme(AssetBundle bundle) async {
  try {
    return (await bundle.load('assets/logo-vision.png')).buffer.asUint8List();
  } on Object catch (e) {
    debugPrint('Sense logo-vision.png ($e): faig servir logo-white.png');
    return (await bundle.load('assets/logo-white.png')).buffer.asUint8List();
  }
}

Future<Uint8List> fesInformePdf(Vehicle vehicle, Informe informe) async {
  Future<ByteData> font(int pes) =>
      rootBundle.load('assets/fonts/fira-$pes.ttf');
  final locals = (await FotosLocals.obre()).de(vehicle.id);
  return informePdf(
    vehicle: vehicle,
    informe: informe,
    data: DateTime.now(),
    recursos: RecursosPdf(
      normal: await font(400),
      mitjana: await font(500),
      negreta: await font(700),
      extra: await font(800),
      logo: await logoInforme(rootBundle),
    ),
    fotos: FotosInforme(
      flanc: {
        for (final MapEntry(:key, :value) in locals.flanc.entries)
          key: [for (final cami in value) ?await _perAlPdf(cami)],
      },
      moneda: {
        for (final MapEntry(:key, :value) in locals.moneda.entries)
          key: {
            for (final MapEntry(key: zona, value: cami) in value.entries)
              zona: ?await _perAlPdf(cami),
          },
      },
      danys: [
        for (final d in vehicle.danys)
          if (d.foto case final cami?) await _perAlPdf(cami) else null,
      ],
    ),
  );
}

/// La foto en JPEG de 1200 px de costat com a molt, perquè el PDF no pesi massa.
/// Null si el fitxer ja no hi és.
Future<Uint8List?> _perAlPdf(String cami) async {
  final fitxer = File(cami);
  if (!fitxer.existsSync()) return null;
  final bytes = await fitxer.readAsBytes();
  final jpeg = bytes.length > 2 && bytes[0] == 0xFF && bytes[1] == 0xD8;
  if (jpeg && bytes.length < 400 * 1024) return bytes;
  try {
    final codec = await ui.instantiateImageCodecWithSize(
      await ui.ImmutableBuffer.fromUint8List(bytes),
      getTargetSize: (ample, alt) {
        final k = 1200 / (ample > alt ? ample : alt);
        return k >= 1
            ? ui.TargetImageSize(width: ample, height: alt)
            : ui.TargetImageSize(
                width: (ample * k).round(),
                height: (alt * k).round(),
              );
      },
    );
    final imatge = (await codec.getNextFrame()).image;
    final rgba = await imatge.toByteData();
    final (ample, alt) = (imatge.width, imatge.height);
    imatge.dispose();
    if (rgba == null) return null;
    return await Isolate.run(
      () => img.encodeJpg(
        img.Image.fromBytes(
          width: ample,
          height: alt,
          bytes: rgba.buffer,
          numChannels: 4,
        ),
        quality: 82,
      ),
    );
  } on Object catch (e) {
    debugPrint('No s\'ha pogut preparar $cami per al PDF: $e');
    return null;
  }
}
