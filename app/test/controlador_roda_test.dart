import 'dart:async';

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

/// Cada foto es llegeix quan el test ho diu.
class LectorLent implements LectorText {
  final _textos = <String, Completer<String>>{};
  final demanades = <String>[];

  Completer<String> _de(String cami) =>
      _textos.putIfAbsent(cami, Completer.new);

  void acaba(String cami, String text) => _de(cami).complete(text);
  void falla(String cami) => _de(cami).completeError(Exception('OCR'));

  @override
  Future<String> llegeix(String camiImatge) {
    demanades.add(camiImatge);
    return _de(camiImatge).future;
  }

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
    await c.accepta(c.novaFoto('foto.jpg'));
    expect(c.dades?.mida?.toString(), '205/55 R16');
    expect(c.dades?.textCanonic, 'Michelin 205/55 R16 91V DOT 3423');
    expect(c.camp(CampFlanc.amplada), '205');
    expect(c.origenFlanc, Origen.ocr);
  });

  test('corregir una casella després de la foto', () async {
    final c = controlador(ocr: '207/55 R16 91V');
    await c.accepta(c.novaFoto('foto.jpg'));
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
    await c.accepta(c.novaFoto('foto.jpg'));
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
    await c.accepta(c.novaFoto('foto.jpg'));
    expect(c.fotos.single.cami, 'foto.jpg');
  });

  test('si llegeix text sense dades, deixa el text cru per corregir', () async {
    final c = controlador(ocr: 'TUBELESS\nRADIAL');
    await c.accepta(c.novaFoto('foto.jpg'));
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
    await c.accepta(c.novaFoto('mida.jpg'));
    await c.accepta(c.novaFoto('dot.jpg'));
    await c.accepta(c.novaFoto('marca.jpg'));
    expect(c.dades?.textCanonic, 'Michelin 205/55 R16 91V DOT 3423');
    c.treuFoto(1);
    expect(c.dades?.dot, isNull);
  });

  test('les línies redreçades voten juntes amb la seva foto', () async {
    final c = controlador(
      perFoto: {'foto.jpg': 'EfficientGrip', 'linia.jpg': '205/55R16 94W'},
    );
    final lectura = c.novaFoto('foto.jpg');
    await c.llegeixLinia(lectura, Future.value(['linia.jpg']));
    await c.accepta(lectura);
    expect(c.fotos.single.linies, 1);
    expect(c.dades?.mida?.toString(), '205/55 R16');
    expect(c.dades?.marca, 'Goodyear');
  });

  test('una línia no canvia res fins que s\'accepta', () async {
    final c = controlador(
      perFoto: {
        'mida.jpg': '205/55R16 94W',
        'dot.jpg': 'DOT 3423',
        'foto.jpg': 'EfficientGrip',
      },
    );
    final lectura = c.novaFoto('foto.jpg');
    await c.llegeixLinia(lectura, Future.value(['mida.jpg']));
    await c.llegeixLinia(lectura, Future.value(['dot.jpg']));
    expect(lectura.dades.mida?.toString(), '205/55 R16');
    expect(c.dades, isNull);
    expect(c.fotos, isEmpty);

    final resta = c.accepta(lectura);
    // Surt de seguida, mentre encara es llegeix la resta de la foto.
    expect(c.camp(CampFlanc.amplada), '205');
    expect(c.camp(CampFlanc.dot), '3423');
    expect(c.camp(CampFlanc.marca), '');
    await resta;
    expect(c.dades?.textCanonic, 'Goodyear 205/55 R16 94W DOT 3423');
    expect(c.fotos.single.linies, 2);
  });

  test(
    'si a la línia no s\'ha trobat res, les caselles queden buides',
    () async {
      final c = controlador(perFoto: {'linia.jpg': 'XXXX'});
      final lectura = c.novaFoto('foto.jpg');
      await c.llegeixLinia(lectura, Future.value(['linia.jpg']));
      await c.accepta(lectura);
      expect(CampFlanc.values.map(c.camp), everyElement(''));
    },
  );

  test('mida dubtosa: ofereix les opcions i el recepcionista tria', () async {
    final c = controlador(
      perFoto: {'linia.jpg': '2D5/SSR1S', 'foto.jpg': '2D5/5SR1S DOT 2125'},
    );
    final lectura = c.novaFoto('foto.jpg');
    await c.llegeixLinia(lectura, Future.value(['linia.jpg']));
    await c.accepta(lectura);
    // 205/55 R15 no és una mida habitual i 205/55 R16 sí: es tria sola.
    expect(c.dades?.mida?.toString(), '205/55 R16');
    expect(c.alternativesMida, ['205/55 R16', '205/55 R15']);

    c.triaMida('205/55 R15');
    expect(c.dades?.mida?.toString(), '205/55 R15');
    // Es mou la tria, no les opcions.
    expect(c.alternativesMida, ['205/55 R16', '205/55 R15']);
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
      final lectura = c.novaFoto('foto.jpg');
      await c.llegeixLinia(lectura, Future.value(['linia.jpg']));
      await c.accepta(lectura);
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

  group('lectura en segon pla', () {
    late LectorLent lector;
    late ControladorRoda c;

    setUp(() {
      lector = LectorLent();
      taller = TallerFals();
      c = ControladorRoda(
        lector: lector,
        taller: taller,
        vehicleId: _id,
        posicio: Posicio.de,
      );
    });

    test('la foto es llegeix mentre es passa el dit, un sol cop', () async {
      final lectura = c.novaFoto('foto.jpg');
      unawaited(c.llegeixFoto(lectura));
      lector.acaba('foto.jpg', '205/55 R16 91V');
      await pumpEventQueue();
      expect(lectura.dades.mida?.toString(), '205/55 R16');
      expect(c.dades, isNull);
      await c.accepta(lectura);
      expect(c.dades?.mida?.toString(), '205/55 R16');
      expect(lector.demanades, ['foto.jpg']);
    });

    test('acceptar no espera la línia, i no bloqueja res', () async {
      final lectura = c.novaFoto('foto.jpg');
      unawaited(c.llegeixLinia(lectura, Future.value(['linia.jpg'])));
      final resta = c.accepta(lectura);
      expect(c.fotos, hasLength(1));
      expect(c.llegint, isTrue);
      expect(c.ocupat, isFalse);
      c.canviaCamp(CampFlanc.dot, '3423');
      lector.acaba('linia.jpg', '205/55 R16 91V DOT 2125');
      await pumpEventQueue();
      expect(c.camp(CampFlanc.amplada), '205');
      expect(c.camp(CampFlanc.dot), '3423');
      lector.acaba('foto.jpg', '');
      await resta;
      expect(c.llegint, isFalse);
    });

    test('el que es dona per bo no canvia; el buit sí que arriba', () async {
      final lectura = c.novaFoto('foto.jpg');
      unawaited(c.llegeixLinia(lectura, Future.value(['linia.jpg'])));
      lector.acaba('linia.jpg', '205/55 R16');
      await pumpEventQueue();
      final resta = c.accepta(lectura);
      c.confirmaFlanc();
      lector.acaba('foto.jpg', '225/45 R17 94W\n225/45 R17\nDOT 3423');
      await resta;
      expect(c.dades?.mida?.toString(), '205/55 R16');
      expect(c.dades?.dot?.codi, '3423');
    });

    test('desar espera el que encara es llegeix', () async {
      unawaited(c.accepta(c.novaFoto('foto.jpg')));
      final desat = c.desa();
      await pumpEventQueue();
      expect(taller.desats, isEmpty);
      lector.acaba('foto.jpg', 'DOT 3423');
      expect(await desat, isTrue);
      expect(taller.desats.single.$3.flanc?.dot?.codi, '3423');
    });

    test(
      'descartar o treure una foto que es llegeix no deixa rastre',
      () async {
        final enrere = c.novaFoto('enrere.jpg');
        unawaited(c.llegeixFoto(enrere));
        c.descarta(enrere);
        lector.acaba('enrere.jpg', '205/55 R16');
        unawaited(c.accepta(c.novaFoto('treta.jpg')));
        c.treuFoto(0);
        lector.acaba('treta.jpg', '205/55 R16');
        await pumpEventQueue();
        expect(c.dades, isNull);
        expect(c.fotos, isEmpty);
        expect(c.llegint, isFalse);
      },
    );

    test("l'avanç és el que s'ha llegit de debò", () async {
      final lectura = c.novaFoto('foto.jpg');
      unawaited(c.llegeixLinia(lectura, Future.value(['linia.jpg'])));
      final resta = c.accepta(lectura);
      await pumpEventQueue();
      expect(c.avanc, 0);
      lector.acaba('linia.jpg', '205/55 R16');
      await pumpEventQueue();
      // La línia, i les sis versions que s'esperen de la foto.
      expect(c.avanc, 1 / 7);
      lector.acaba('foto.jpg', '');
      await resta;
      expect((lectura.fets, lectura.total), (2, 2));
    });

    test('si una part falla, la resta continua i es veu el missatge', () async {
      final lectura = c.novaFoto('foto.jpg');
      unawaited(c.llegeixLinia(lectura, Future.value(['linia.jpg'])));
      final resta = c.accepta(lectura);
      lector.falla('foto.jpg');
      lector.acaba('linia.jpg', '205/55 R16');
      await resta;
      expect(c.dades?.mida?.toString(), '205/55 R16');
      expect(c.error, isNotNull);
    });

    test('la mida triada mentre es llegeix no es canvia sola', () async {
      final lectura = c.novaFoto('foto.jpg');
      unawaited(c.llegeixLinia(lectura, Future.value(['linia.jpg'])));
      lector.acaba('linia.jpg', '2D5/SSR1S');
      await pumpEventQueue();
      final resta = c.accepta(lectura);
      final ordre = c.alternativesMida;
      expect(ordre, contains('205/65 R15'));
      c.triaMida('205/65 R15');
      lector.acaba('foto.jpg', '2D5/5SR1S');
      await resta;
      expect(c.dades?.mida?.toString(), '205/65 R15');
      expect(c.alternativesMida, ordre);
    });

    test('sortir de la roda mentre es llegeix no peta', () async {
      unawaited(c.accepta(c.novaFoto('foto.jpg')));
      c.dispose();
      lector.acaba('foto.jpg', '205/55 R16');
      await pumpEventQueue();
    });
  });
}
