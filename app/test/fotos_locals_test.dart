// Les fotos que es queden al mòbil: desar, substituir, trobar i esborrar.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/contracte/model.dart';
import 'package:rodi_vision/dades/arxiu_fotos.dart';
import 'package:rodi_vision/dades/fotos_locals.dart';

void main() {
  final missatger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const canal = MethodChannel('plugins.flutter.io/path_provider');
  late Directory arrel;

  setUp(() {
    arrel = Directory.systemTemp.createTempSync('fotos');
    missatger.setMockMethodCallHandler(canal, (_) async => arrel.path);
  });
  tearDown(() {
    missatger.setMockMethodCallHandler(canal, null);
    arrel.deleteSync(recursive: true);
  });

  String foto(String nom) =>
      (File('${arrel.path}/$nom')..writeAsStringSync(nom)).path;

  test('cada foto torna amb la seva roda, part i vehicle', () async {
    final locals = await FotosLocals.obre();
    await locals.desaRoda(
      'v1',
      Posicio.de,
      flanc: [foto('a'), foto('b')],
      moneda: {Zona.centre: foto('m')},
    );
    await locals.desaRoda('v2', Posicio.de, flanc: [foto('c')]);

    final (:flanc, :moneda) = locals.de('v1');
    expect(flanc.keys, [Posicio.de]);
    expect(
      [for (final f in flanc[Posicio.de]!) File(f).readAsStringSync()],
      ['a', 'b'],
    );
    expect(moneda[Posicio.de]!.keys, [Zona.centre]);
    expect(locals.de('v3').flanc, isEmpty);
  });

  test('les fotos noves del flanc substitueixen les d\'abans', () async {
    final locals = await FotosLocals.obre();
    await locals.desaRoda('v', Posicio.pd, flanc: [foto('a'), foto('b')]);
    await locals.desaRoda('v', Posicio.pd, flanc: [foto('c')]);
    final f = locals.de('v').flanc[Posicio.pd]!.single;
    expect(File(f).readAsStringSync(), 'c');
  });

  test('sense fotos noves no s\'esborren les que hi ha', () async {
    final locals = await FotosLocals.obre();
    await locals.desaRoda('v', Posicio.pd, flanc: [foto('a')]);
    await locals.desaRoda('v', Posicio.pd);
    expect(locals.de('v').flanc[Posicio.pd], hasLength(1));
  });

  test('la foto de la moneda s\'esborra si la fondària és a mà', () async {
    final locals = await FotosLocals.obre();
    await locals.desaRoda('v', Posicio.dd, moneda: {Zona.centre: foto('m')});
    await locals.desaRoda('v', Posicio.dd, moneda: {Zona.centre: null});
    expect(locals.de('v').moneda, isEmpty);
  });

  test('una foto que ja no hi és no impedeix desar la roda', () async {
    final locals = await FotosLocals.obre();
    await locals.desaRoda('v', Posicio.dd, flanc: ['${arrel.path}/no-hi-es']);
    expect(locals.de('v').flanc, isEmpty);
  });

  test('esborrar un vehicle només s\'endú les seves fotos', () async {
    final seva = await desaFoto(Uint8List.fromList([1]), 'dany_v1_1.jpg');
    final altra = await copiaFoto(foto('x'), 'dany_v2_1.jpg');
    await esborraFotosVehicle('v1');
    expect(File(seva).existsSync(), isFalse);
    expect(File(altra).readAsStringSync(), 'x');
  });

  test('esborrar sense cap foto i arxivar-ne una que falta no peten', () async {
    await esborraFotosVehicle('v1');
    await arxivaFoto('${arrel.path}/no-hi-es', 'x.jpg');
  });
}
