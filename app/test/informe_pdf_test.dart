// L'informe en PDF: el logotip, les fotos de cada part i la mesura dibuixada.

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rodi_vision/contracte/model.dart';
import 'package:rodi_vision/informe/pdf.dart';
import 'package:rodi_vision/informe/regles.dart';
import 'package:rodi_vision/profunditat/marca_foto.dart';

ByteData _font(int pes) =>
    ByteData.sublistView(File('assets/fonts/fira-$pes.ttf').readAsBytesSync());

/// Els JPEG dins el PDF (les fotos hi van tal qual, amb DCTDecode).
List<img.Image> _jpegs(Uint8List pdf) {
  final trobats = <img.Image>[];
  for (var i = 0; i < pdf.length - 3; i++) {
    if (pdf[i] != 0xFF || pdf[i + 1] != 0xD8 || pdf[i + 2] != 0xFF) continue;
    final fi = _cerca(pdf, '\nendstream', i);
    if (fi < 0) break;
    final foto = img.decodeJpg(Uint8List.sublistView(pdf, i, fi));
    if (foto != null) trobats.add(foto);
    i = fi;
  }
  return trobats;
}

int _cerca(Uint8List bytes, String text, [int des = 0]) {
  final codis = text.codeUnits;
  for (var i = des; i <= bytes.length - codis.length; i++) {
    var ok = true;
    for (var j = 0; j < codis.length && ok; j++) {
      ok = bytes[i + j] == codis[j];
    }
    if (ok) return i;
  }
  return -1;
}

int _compta(Uint8List bytes, String text) {
  var n = 0;
  for (var i = _cerca(bytes, text); i >= 0; i = _cerca(bytes, text, i + 1)) {
    n++;
  }
  return n;
}

bool _prop(img.Pixel p, (int, int, int) c) =>
    (p.r - c.$1).abs() < 40 &&
    (p.g - c.$2).abs() < 40 &&
    (p.b - c.$3).abs() < 40;

void main() {
  test(
    'el PDF porta el logotip, la foto de la moneda marcada i la del dany',
    () async {
      // Moneda clara de radi 200 sobre goma negra; la goma talla a y = 708.
      const ample = 800, alt = 1000;
      const centre = Offset(400, 500);
      const r = 200.0;
      final rgba = Uint8List(ample * alt * 4);
      for (var y = 0; y < alt; y++) {
        for (var x = 0; x < ample; x++) {
          final dins =
              (Offset(x.toDouble(), y.toDouble()) - centre).distance < r;
          final v = dins && y < 648 ? 190 : 15;
          rgba.setAll((y * ample + x) * 4, [v, v, v, 255]);
        }
      }
      final contorn = [
        for (var i = 0; i < 96; i++)
          centre + Offset(cos(i * pi / 48), sin(i * pi / 48)) * r,
      ];
      final fotoMoneda = marcaFoto(
        rgba,
        ample,
        alt,
        contorn: contorn,
        goma: (const Offset(266, 648), const Offset(534, 648)),
      );

      final fotoDany = img.Image(width: 640, height: 480);
      img.fill(fotoDany, color: img.ColorRgb8(30, 90, 160));
      final vehicle = Vehicle(
        id: '6f1c2a9e-3b4d-4c8e-9a1f-2d3e4f5a6b7c',
        matricula: '1234KLM',
        pneumatics: const {
          Posicio.de: Pneumatic(
            profunditatMm: Profunditat(centre: 3.0),
            origen: Origens(profunditat: Origen.foto),
          ),
        },
        danys: const [Dany(zona: 'Porta dreta', tipus: 'Ratllada')],
      );

      final pdf = await informePdf(
        vehicle: vehicle,
        informe: generaInforme(vehicle),
        fotos: FotosInforme(
          moneda: {
            Posicio.de: {Zona.centre: fotoMoneda},
          },
          danys: [img.encodeJpg(fotoDany)],
        ),
        recursos: RecursosPdf(
          normal: _font(400),
          mitjana: _font(500),
          negreta: _font(700),
          extra: _font(800),
          logo: File('assets/logo-vision.png').readAsBytesSync(),
        ),
        data: DateTime(2026, 11, 28),
      );
      if (Platform.environment['PDF_SORTIDA'] case final cami?) {
        File(cami).writeAsBytesSync(pdf);
      }

      // S'obre: capçalera i final de PDF, i les imatges hi són com a objectes.
      expect(String.fromCharCodes(pdf.sublist(0, 5)), '%PDF-');
      expect(_cerca(pdf, '%%EOF', pdf.length - 40), greaterThan(0));
      // El logotip (761×96, amb la seva transparència) i les dues fotos.
      expect(_compta(pdf, '/Subtype/Image/Width 761/Height 96'), 2);
      expect(_compta(pdf, '/Subtype/Image/Width $ample/Height $alt'), 1);
      expect(_compta(pdf, '/Subtype/Image/Width 640/Height 480'), 1);

      final fotos = _jpegs(pdf);
      expect(fotos, hasLength(2));
      final moneda = fotos.firstWhere((f) => f.width == ample);
      final dany = fotos.firstWhere((f) => f.width == 640);
      expect(_prop(dany.getPixel(320, 240), (30, 90, 160)), isTrue);
      // El cercle groc passa pel punt de dalt i pel de l'esquerra de la moneda.
      expect(_prop(moneda.getPixel(400, 300), colorCercle), isTrue);
      expect(_prop(moneda.getPixel(200, 500), colorCercle), isTrue);
      // La línia taronja de la goma, al mig i per fora de la moneda.
      expect(_prop(moneda.getPixel(400, 648), colorGoma), isTrue);
      expect(_prop(moneda.getPixel(240, 648), colorGoma), isTrue);
      // Lluny de les marques, la foto és la de sempre.
      expect(_prop(moneda.getPixel(400, 450), (190, 190, 190)), isTrue);
    },
  );
}
