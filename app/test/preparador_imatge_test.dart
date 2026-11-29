import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rodi_vision/flanc/desenrotlla.dart';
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

  group('la línia repassada amb el dit', () {
    final missatger =
        TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    const canal = MethodChannel('plugins.flutter.io/path_provider');
    late Directory dir;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('franja');
      missatger.setMockMethodCallHandler(canal, (_) async => dir.path);
    });
    tearDown(() {
      missatger.setMockMethodCallHandler(canal, null);
      dir.deleteSync(recursive: true);
    });

    String foto(int ample, int alt) {
      final cami = '${dir.path}/foto.jpg';
      File(
        cami,
      ).writeAsBytesSync(img.encodeJpg(img.Image(width: ample, height: alt)));
      return cami;
    }

    test('tres alçades i sis versions de cada una: 18 lectures', () async {
      final base = await const EinesFoto().base(foto(800, 400));
      final arc = Arc((x: 100, y: 200), (x: 400, y: 180), (x: 700, y: 200));
      final franges = await const EinesFoto().franges(base, arc, 60);
      expect(franges, hasLength(3));
      final versions = {
        for (final f in franges)
          ...await PreparadorImatgeReal().variantsFranja(f),
      };
      expect(versions, hasLength(18));
      for (final v in versions) {
        expect(img.decodeImage(File(v).readAsBytesSync()), isNotNull);
      }
    });

    test('una foto massa gran es redueix conservant la forma', () async {
      final base = await const EinesFoto().base(foto(1000, 4000));
      expect((base.ample, base.alt), (750, 3000));
    });

    test('un fitxer que no és cap foto avisa', () async {
      final cami = '${dir.path}/res.jpg';
      File(cami).writeAsStringSync('això no és una foto');
      await expectLater(const EinesFoto().base(cami), throwsException);
    });
  });
}
