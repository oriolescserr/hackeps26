import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/contracte/model.dart';
import 'package:rodi_vision/dades/taller.dart';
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

/// Apunta les rodes que es desen, o falla amb `error`.
class TallerFals implements Taller {
  TallerFals({this.error});
  final String? error;
  final desats = <(String, Posicio, Pneumatic)>[];

  @override
  Future<Vehicle> desaPneumatic(
    String vehicleId,
    Posicio posicio,
    Pneumatic pneumatic,
  ) async {
    if (error case final error?) throw ErrorTaller(error);
    desats.add((vehicleId, posicio, pneumatic));
    return Vehicle.nou('1234KLM');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late TallerFals taller;

  ControladorRoda controlador({
    String ocr = '',
    Map<String, String> perFoto = const {},
    String? error,
  }) {
    taller = TallerFals(error: error);
    return ControladorRoda(
      lector: LectorFals(ocr, perFoto: perFoto),
      taller: taller,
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
    expect(c.dades?.textCanonic, 'Michelin 205/55 R16 91V DOT 3423');
    expect(c.camp(CampFlanc.amplada), '205');
    expect(c.origenFlanc, Origen.ocr);
  });

  test('corregir una casella després de la foto', () async {
    final c = controlador(ocr: '207/55 R16 91V');
    await c.afegeixFoto('foto.jpg');
    expect(c.dades?.mida, isNull);
    c.canviaCamp(CampFlanc.amplada, '205');
    c.canviaCamp(CampFlanc.perfil, '55');
    c.canviaCamp(CampFlanc.construccio, 'r');
    c.canviaCamp(CampFlanc.llanta, '16');
    expect(c.dades?.mida?.toString(), '205/55 R16');
    expect(c.origenFlanc, Origen.corregit);
  });

  test('sense foto es pot escriure tot a mà', () {
    final c = controlador();
    c.canviaCamp(CampFlanc.amplada, '205');
    expect(c.dades?.mida, isNull); // falten tres caselles
    expect(c.midaIncompleta, isTrue);
    c.canviaCamp(CampFlanc.perfil, '55');
    c.canviaCamp(CampFlanc.construccio, 'R');
    c.canviaCamp(CampFlanc.llanta, '16');
    c.canviaCamp(CampFlanc.carrega, '91');
    c.canviaCamp(CampFlanc.velocitat, 'v');
    c.canviaCamp(CampFlanc.dot, '3423');
    c.canviaCamp(CampFlanc.marca, 'Michelin');
    expect(c.dades?.textCanonic, 'Michelin 205/55 R16 91V DOT 3423');
    expect(c.dades?.carrega?.kg, 615);
    expect(c.origenFlanc, Origen.manual);

    c.canviaCamp(CampFlanc.dot, '9923');
    expect(c.dades?.dot, isNull);
    for (final camp in CampFlanc.values) {
      c.canviaCamp(camp, '');
    }
    expect(c.pneumatic.flanc, isNull);
    expect(c.pneumatic.origen.flanc, isNull);
  });

  test('una foto nova no trepitja el que s\'ha escrit a mà', () async {
    final c = controlador(ocr: '205/55 R16 91V');
    c.canviaCamp(CampFlanc.marca, 'Pirelli');
    await c.afegeixFoto('foto.jpg');
    expect(c.dades?.marca, 'Pirelli');
    expect(c.dades?.mida?.toString(), '205/55 R16');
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

  test('desa només aquesta roda', () async {
    final c = controlador();
    c.canviaProfunditat(Zona.centre, '3,2');
    expect(await c.desa(), isTrue);
    final (id, posicio, pneumatic) = taller.desats.single;
    expect(id, _id);
    expect(posicio, Posicio.de);
    expect(pneumatic.profunditatMm?.centre, 3.2);
    expect(pneumatic.origen.flanc, isNull);
    expect(pneumatic.origen.profunditat, Origen.manual);
  });

  test('si el taller falla, es veu un missatge i no es perd res', () async {
    final c = controlador(error: 'No es pot desar.');
    c.canviaProfunditat(Zona.centre, '3,2');
    expect(await c.desa(), isFalse);
    expect(c.error, 'No es pot desar.');
    expect(c.profunditat.centre, 3.2);
  });

  test('una foto sense text també es queda a la llista', () async {
    final c = controlador(ocr: '  ');
    await c.afegeixFoto('foto.jpg');
    expect(c.fotos.single.cami, 'foto.jpg');
  });

  test('si llegeix text sense dades, deixa el text cru per corregir', () async {
    final c = controlador(ocr: 'TUBELESS\nRADIAL');
    await c.afegeixFoto('foto.jpg');
    expect(c.fotos.single.text, 'TUBELESS\nRADIAL');
    expect(c.dades?.mida, isNull);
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
    await c.afegeixFoto('dot.jpg');
    await c.afegeixFoto('marca.jpg');
    expect(c.dades?.textCanonic, 'Michelin 205/55 R16 91V DOT 3423');
    c.treuFoto(1);
    expect(c.dades?.dot, isNull);
  });

  test('les línies redreçades voten juntes amb la seva foto', () async {
    final c = controlador(
      perFoto: {'foto.jpg': 'EfficientGrip', 'linia.jpg': '205/55R16 94W'},
    );
    await c.afegeixFoto(
      'foto.jpg',
      linies: [
        await c.llegeixLinia(['linia.jpg']),
      ],
    );
    expect(c.fotos.single.linies, 1);
    expect(c.dades?.mida?.toString(), '205/55 R16');
    expect(c.dades?.marca, 'Goodyear');
    expect(c.combinada?.vots['mida'], 1);
  });

  test('una línia no canvia res fins que s\'accepta', () async {
    final c = controlador(
      perFoto: {
        'mida.jpg': '205/55R16 94W',
        'dot.jpg': 'DOT 3423',
        'foto.jpg': 'EfficientGrip',
      },
    );
    final linies = [
      await c.llegeixLinia(['mida.jpg']),
      await c.llegeixLinia(['dot.jpg']),
    ];
    expect(c.dades, isNull);
    expect(c.fotos, isEmpty);

    final lectura = c.afegeixFoto('foto.jpg', linies: linies);
    // Surt de seguida, mentre encara es llegeix la resta de la foto.
    expect(c.camp(CampFlanc.amplada), '205');
    expect(c.camp(CampFlanc.dot), '3423');
    expect(c.camp(CampFlanc.marca), '');
    await lectura;
    expect(c.dades?.textCanonic, 'Goodyear 205/55 R16 94W DOT 3423');
    expect(c.fotos.single.linies, 2);
    expect(c.combinada?.fotos, 1);
  });

  test(
    'si a la línia no s\'ha trobat res, les caselles queden buides',
    () async {
      final c = controlador(perFoto: {'linia.jpg': 'XXXX'});
      await c.afegeixFoto(
        'foto.jpg',
        linies: [
          await c.llegeixLinia(['linia.jpg']),
        ],
      );
      expect(CampFlanc.values.map(c.camp), everyElement(''));
    },
  );

  test('mida dubtosa: ofereix les opcions i el recepcionista tria', () async {
    final c = controlador(
      perFoto: {'linia.jpg': '2D5/SSR1S', 'foto.jpg': '2D5/5SR1S DOT 2125'},
    );
    await c.afegeixFoto(
      'foto.jpg',
      linies: [
        await c.llegeixLinia(['linia.jpg']),
      ],
    );
    // 205/55 R15 no és una mida habitual i 205/55 R16 sí: es tria sola.
    expect(c.dades?.mida?.toString(), '205/55 R16');
    expect(c.alternativesMida, ['205/55 R16', '205/55 R15']);

    c.triaMida('205/55 R15');
    expect(c.dades?.mida?.toString(), '205/55 R15');
    c.triaMida('205/55 R16');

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
      await c.afegeixFoto(
        'foto.jpg',
        linies: [
          await c.llegeixLinia(['linia.jpg']),
        ],
      );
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
