import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rodi_vision/flanc/preparador_imatge.dart';

void main() {
  test('fa la foto original i cinc versions, i redueix les fotos grans', () {
    final dir = Directory.systemTemp.createTempSync('flanc');
    addTearDown(() => dir.deleteSync(recursive: true));
    final foto = img.Image(width: 3000, height: 1500)
      ..clear(img.ColorRgb8(40, 40, 40));
    final cami = '${dir.path}/foto.jpg';
    File(cami).writeAsBytesSync(img.encodeJpg(foto));

    final versions = fesVariants(cami, '${dir.path}/v');

    expect(versions.first, cami);
    expect(versions, hasLength(6));
    final girada = img.decodeImage(File(versions.last).readAsBytesSync())!;
    expect(
      [girada.width, girada.height],
      [1000, 2000],
    ); // reduïda i girada 270°
  });
}
