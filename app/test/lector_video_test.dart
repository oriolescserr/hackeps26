// El pont amb el codi natiu: els noms, les unitats i els tipus del canal.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/danys/lector_video.dart';

void main() {
  final missatger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const canal = MethodChannel('rodi/video');
  final crides = <MethodCall>[];
  Object? resposta;

  setUp(() {
    crides.clear();
    missatger.setMockMethodCallHandler(canal, (c) async {
      crides.add(c);
      return resposta;
    });
  });
  tearDown(() => missatger.setMockMethodCallHandler(canal, null));

  test('la durada ve en mil·lisegons', () async {
    resposta = 12500;
    expect(await LectorVideoNatiu().obre('/v.mp4'), 12.5);
    expect((crides.single.method, crides.single.arguments), ('obre', '/v.mp4'));
  });

  test('l\'instant es demana en microsegons', () async {
    resposta = {'ample': 1, 'alt': 2, 'rgba': Uint8List(8)};
    final f = (await LectorVideoNatiu().fotograma(1.5))!;
    expect(crides.single.arguments, 1500000);
    expect((f.ample, f.alt, f.rgba.length), (1, 2, 8));
  });

  test('un fotograma que no surt és null', () async {
    resposta = null;
    expect(await LectorVideoNatiu().fotograma(0), isNull);
  });

  test('tanca', () async {
    resposta = null;
    await LectorVideoNatiu().tanca();
    expect(crides.single.method, 'tanca');
  });
}
