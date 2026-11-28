import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rodi_vision/contracte/model.dart';
import 'package:rodi_vision/dades/client_taller.dart';
import 'package:rodi_vision/flanc/lector_text.dart';
import 'package:rodi_vision/pantalles/roda/controlador_roda.dart';

const _id = '6f1c2a9e-3b4d-4c8e-9a1f-2d3e4f5a6b7c';

/// Fa veure que ML Kit ha llegit aquest text.
class LectorFals implements LectorText {
  LectorFals(this.text, {this.perFoto = const {}});
  final String text;

  /// Text diferent per a fotos concretes.
  final Map<String, String> perFoto;

  @override
  Future<String> llegeix(String camiImatge) async =>
      perFoto[camiImatge] ?? text;

  @override
  Future<void> tanca() async {}
}

void main() {
  late List<http.Request> peticions;

  ControladorRoda controlador({
    String ocr = '',
    Map<String, String> perFoto = const {},
    int estatHttp = 200,
  }) {
    peticions = [];
    final client = MockClient((peticio) async {
      peticions.add(peticio);
      return http.Response(
        jsonEncode({'id': _id, 'matricula': '1234KLM'}),
        estatHttp,
      );
    });
    return ControladorRoda(
      lector: LectorFals(ocr, perFoto: perFoto),
      taller: ClientTaller(urlBase: () => 'http://taller:8000', client: client),
      vehicleId: _id,
      posicio: Posicio.de,
    );
  }

  test('la foto omple els camps i deixa una línia neta per corregir', () async {
    final c = controlador(
      ocr: 'MICHELIN\nPRIMACY 4\n205/55 R16\n91V\nDOT EX 4B2X 3HT 3423',
    );
    await c.afegeixFoto('foto.jpg');
    expect(c.dades?.mida?.toString(), '205/55 R16');
    expect(c.textFlanc, 'Michelin 205/55 R16 91V DOT 3423');
    expect(c.origenFlanc, Origen.ocr);
  });

  test('corregir la lectura la torna a interpretar', () async {
    final c = controlador(ocr: '207/55 R16 91V');
    await c.afegeixFoto('foto.jpg');
    expect(c.dades?.mida, isNull);
    c.corregeixText('205/55 R16 91V');
    expect(c.dades?.mida?.amplada, 205);
    expect(c.origenFlanc, Origen.corregit);
  });

  test('profunditat amb coma o punt; rebutja valors impossibles', () {
    final c = controlador();
    expect(c.canviaProfunditat(Zona.interior, '4,8'), isTrue);
    expect(c.canviaProfunditat(Zona.centre, '5.0'), isTrue);
    expect(c.canviaProfunditat(Zona.exterior, '45'), isFalse);
    expect(c.profunditat.interior, 4.8);
    expect(c.profunditat.centre, 5.0);
    expect(c.profunditat.exterior, isNull);
  });

  test('desa envia només aquesta roda', () async {
    final c = controlador();
    c.canviaProfunditat(Zona.centre, '3,2');
    expect(await c.desa(), isTrue);
    final peticio = peticions.single;
    expect(peticio.method, 'PUT');
    expect(peticio.url.path, '/api/vehicles/$_id/pneumatics/DE');
    final cos = jsonDecode(peticio.body) as Map<String, dynamic>;
    expect(cos['profunditat_mm'], {
      'interior': null,
      'centre': 3.2,
      'exterior': null,
    });
    expect(cos['origen'], {'flanc': null, 'profunditat': 'manual'});
  });

  test('si el taller falla, es veu un missatge i no es perd res', () async {
    final c = controlador(estatHttp: 500);
    c.canviaProfunditat(Zona.centre, '3,2');
    expect(await c.desa(), isFalse);
    expect(c.error, contains('500'));
    expect(c.profunditat.centre, 3.2);
  });

  test('si la foto no té text, ho diu i no es queda en blanc', () async {
    final c = controlador(ocr: '  ');
    await c.afegeixFoto('foto.jpg');
    expect(c.avis, contains('cap text'));
    expect(c.fotos.single.cami, 'foto.jpg');
  });

  test('si llegeix text sense dades, deixa el text cru per corregir', () async {
    final c = controlador(ocr: 'TUBELESS\nRADIAL');
    await c.afegeixFoto('foto.jpg');
    expect(c.textFlanc, 'TUBELESS RADIAL');
    expect(c.avis, contains('cap dada'));
  });

  test(
    "l'origen de la profunditat és foto només si totes venen de la moneda",
    () {
      final c = controlador();
      c.canviaProfunditat(Zona.interior, '4,2', desDeFoto: true);
      expect(c.pneumatic.origen.profunditat, Origen.foto);
      c.canviaProfunditat(Zona.centre, '4,5');
      expect(c.pneumatic.origen.profunditat, Origen.manual);
    },
  );

  test('diverses fotos: cada una aporta el que veu i es combinen', () async {
    final c = controlador(
      perFoto: {
        'mida.jpg': '205/55 R16 91V',
        'dot.jpg': 'DOT 4B2X 3HT 3423',
        'marca.jpg': 'MICHELIN PRIMACY 4',
      },
    );
    await c.afegeixFoto('mida.jpg');
    expect(c.avis, contains('DOT'));
    await c.afegeixFoto('dot.jpg');
    await c.afegeixFoto('marca.jpg');
    expect(c.textFlanc, 'Michelin 205/55 R16 91V DOT 3423');
    expect(c.avis, isNull);
    c.treuFoto(1);
    expect(c.dades?.dot, isNull);
  });

  test('les línies redreçades voten juntes amb la seva foto', () async {
    final c = controlador(
      perFoto: {'foto.jpg': 'EfficientGrip', 'linia.jpg': '205/55R16 94W'},
    );
    await c.afegeixFoto('foto.jpg', franges: ['linia.jpg']);
    expect(c.fotos.single.franges, 1);
    expect(c.dades?.mida?.toString(), '205/55 R16');
    expect(c.dades?.marca, 'Goodyear');
    expect(c.combinada?.vots['mida'], 1);
  });

  test('mida dubtosa: ofereix les opcions i el recepcionista tria', () async {
    final c = controlador(
      perFoto: {'linia.jpg': '2D5/SSR1S', 'foto.jpg': '2D5/5SR1S DOT 2125'},
    );
    await c.afegeixFoto('foto.jpg', franges: ['linia.jpg']);
    // 205/55 R15 no és una mida habitual i 205/55 R16 sí: es tria sola.
    expect(c.dades?.mida?.toString(), '205/55 R16');
    expect(c.alternativesMida, ['205/55 R16', '205/55 R15']);

    c.triaMida('205/55 R15');
    expect(c.dades?.mida?.toString(), '205/55 R15');
    c.triaMida('205/55 R16');
    expect(c.avis, contains('94W'));

    c.triaMida('205/55 R16');
    expect(c.dades?.mida?.toString(), '205/55 R16');
    expect(c.origenFlanc, Origen.corregit);
    expect(c.alternativesMida.first, '205/55 R16');
  });

  test(
    'sense llanta: es tria entre les mides habituals i es conserva el DOT',
    () async {
      final c = controlador(
        perFoto: {'linia.jpg': '2D5S5R5', 'foto.jpg': 'DOT 2125'},
      );
      await c.afegeixFoto('foto.jpg', franges: ['linia.jpg']);
      expect(c.dades?.mida, isNull);
      expect(c.alternativesMida, [
        '205/55 R16',
        '205/55 R17',
        '205/65 R15',
        '205/65 R16',
      ]);

      c.triaMida('205/55 R16');
      expect(c.dades?.mida?.toString(), '205/55 R16');
      expect(c.dades?.dot?.codi, '2125');
    },
  );
}
