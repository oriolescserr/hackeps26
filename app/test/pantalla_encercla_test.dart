import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rodi_vision/core/tema.dart';
import 'package:rodi_vision/danys/imatge.dart';
import 'package:rodi_vision/danys/regles.dart';
import 'package:rodi_vision/pantalles/danys/pantalla_encercla.dart';

bool _groc(img.Pixel p) => p.r > 200 && p.g > 170 && p.b < 90;

Fotograma _gris(int ample, int alt) => Fotograma(
  ample,
  alt,
  Uint8List(ample * alt * 4)..fillRange(0, ample * alt * 4, 128),
);

void main() {
  test('l\'anella passa per on s\'ha encerclat, en el tros 4:3', () {
    final foto = img.decodeJpg(
      fotoEncerclada(_gris(800, 1200), const Caixa(300, 500, 200, 100)),
    )!;
    expect((foto.width, foto.height), (800, 600));
    // La finestra comença a y = 250: el centre de l'anella queda a (400, 300).
    expect(_groc(foto.getPixel(300, 300)), isTrue);
    expect(_groc(foto.getPixel(400, 250)), isTrue);
    expect(_groc(foto.getPixel(400, 300)), isFalse);
  });

  test('si l\'anella no cap en el tros, la foto queda sencera', () {
    final foto = img.decodeJpg(
      fotoEncerclada(_gris(800, 1200), const Caixa(100, 100, 600, 1000)),
    )!;
    expect((foto.width, foto.height), (800, 1200));
  });

  testWidgets('encerclar activa ACCEPTAR i un toc no ho esborra', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    final fitxer = File('${dir.path}/foto.jpg')
      ..writeAsBytesSync(img.encodeJpg(img.Image(width: 300, height: 400)));
    // La foto es llegeix i es descodifica fora del rellotge fals.
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(
          theme: temaRodi(),
          home: PantallaEncercla(camiFoto: fitxer.path),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pump();

    bool actiu() =>
        tester.widget<FilledButton>(find.byType(FilledButton)).enabled;
    expect(actiu(), isFalse);

    final foto = find.byKey(const ValueKey('foto'));
    await tester.timedDrag(
      foto,
      const Offset(80, 60),
      const Duration(milliseconds: 200),
    );
    await tester.pump();
    expect(actiu(), isTrue);
    expect(find.text('Per refer-ho, torneu a encerclar.'), findsOneWidget);

    await tester.tap(foto);
    await tester.pump();
    expect(actiu(), isTrue);
  });
}
