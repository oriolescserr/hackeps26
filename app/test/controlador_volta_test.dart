import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/contracte/model.dart';
import 'package:rodi_vision/danys/analitzador.dart';
import 'package:rodi_vision/danys/regles.dart';
import 'package:rodi_vision/pantalles/danys/controlador_volta.dart';

final _trobat = DanyTrobat(
  const Troballa(
    zona: 'Capó',
    tipus: 'Cop',
    confianca: 0.51234,
    segons: 1,
    inici: 1,
    fi: 2,
  ),
  Uint8List(3),
);

final _desats = <List<Dany>>[];

ControladorVolta _controlador(AnalitzaVolta analitza, [List<String>? fotos]) =>
    ControladorVolta(
      vehicleId: 'v1',
      analitza: analitza,
      desa: (nous) async => _desats.add(nous),
      desaFoto: (_, nom) async {
        fotos?.add(nom);
        return '/fotos/$nom';
      },
      ara: () => DateTime.fromMillisecondsSinceEpoch(7),
    );

void main() {
  setUp(_desats.clear);

  test('cada troballa és un dany del detector amb la seva foto', () async {
    final progressos = <String>[];
    final c = _controlador((_, {progres, cancellat}) async {
      progres!(0, 2);
      progres(1, 2);
      return ResultatVolta([_trobat], const Recompte());
    });
    c.addListener(() {
      final p = c.progres;
      if (p != null) progressos.add('${p.fets}/${p.total}');
    });
    final [dany] = (await c.mira('v.mp4'))!;
    expect(_desats, [
      [dany],
    ]);
    expect(dany.origen, 'detector');
    expect((dany.zona, dany.tipus, dany.confianca), ('Capó', 'Cop', 0.512));
    expect(dany.foto, '/fotos/dany_v1_volta_01_7.jpg');
    expect(progressos, ['0/2', '1/2']);
    expect(c.mirant, isFalse);
    expect(c.missatge, isNull);
  });

  test('un vídeo sense danys ho diu', () async {
    final c = _controlador(
      (_, {progres, cancellat}) async => const ResultatVolta([], Recompte()),
    );
    expect(await c.mira('v.mp4'), isEmpty);
    expect(c.missatge, 'El vídeo no ha trobat cap dany.');
  });

  test('cancel·lar no desa res', () async {
    final fotos = <String>[];
    late final ControladorVolta c;
    c = _controlador((_, {progres, cancellat}) async {
      c.cancella();
      return cancellat!() ? null : ResultatVolta([_trobat], const Recompte());
    }, fotos);
    expect(await c.mira('v.mp4'), isNull);
    expect(fotos, isEmpty);
    expect(_desats, isEmpty);
    expect(c.mirant, isFalse);
  });

  test('tancar la pantalla a mitges no peta ni desa', () async {
    final fotos = <String>[];
    late final ControladorVolta c;
    c = _controlador((_, {progres, cancellat}) async {
      c.dispose();
      progres!(1, 2);
      return ResultatVolta([_trobat], const Recompte());
    }, fotos);
    expect(await c.mira('v.mp4'), isNull);
    expect(fotos, isEmpty);
    expect(_desats, isEmpty);
  });

  test('un vídeo que no es pot llegir dona un missatge', () async {
    final c = _controlador(
      (_, {progres, cancellat}) async => throw StateError('trencat'),
    );
    expect(await c.mira('v.mp4'), isNull);
    expect(c.missatge, startsWith("No s'ha pogut mirar el vídeo"));
  });

  test('un altre vídeo substitueix el detector i deixa els manuals', () {
    const manual = Dany(zona: 'Porta', tipus: 'Ratllada');
    const vell = Dany(zona: 'Capó', tipus: 'Cop', origen: 'detector');
    const nou = Dany(zona: 'Sostre', tipus: 'Cop', origen: 'detector');
    expect(substitueixVolta([vell, manual], [nou]), [manual, nou]);
  });
}
