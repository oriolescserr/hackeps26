import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/contracte/model.dart';
import 'package:rodi_vision/dades/taller.dart';
import 'package:rodi_vision/danys/analitzador.dart';
import 'package:rodi_vision/pantalles/danys/voltes.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'la volta acaba a part i no trepitja les rodes ni els manuals',
    () async {
      SharedPreferences.setMockInitialValues({});
      final taller = Taller(await SharedPreferences.getInstance());
      const manual = Dany(zona: 'Porta', tipus: 'Ratllada');
      const vell = Dany(zona: 'Capó', tipus: 'Cop', origen: 'detector');
      await taller.desaVehicle(
        const Vehicle(id: 'v1', matricula: '1234KLM', danys: [vell]),
      );
      final fi = Completer<ResultatVolta>();
      final voltes = Voltes(
        taller,
        analitza: (_, {progres, cancellat}) => fi.future,
      );
      final feina = voltes.de('v1').mira('v.mp4');
      expect(voltes.de('v1').mirant, isTrue);
      expect(voltes.ocupadaPerUnAltre('v2'), isTrue);
      expect(voltes.ocupadaPerUnAltre('v1'), isFalse);

      // Mentrestant es fa una roda i s'afegeix un dany a mà.
      await taller.desaPneumatic('v1', Posicio.de, const Pneumatic());
      await taller.desaDanys('v1', [vell, manual]);

      fi.complete(const ResultatVolta([], Recompte()));
      await feina;
      final v = await taller.vehicle('v1');
      expect(v.danys.map((d) => d.zona), ['Porta']);
      expect(v.pneumatics.keys, [Posicio.de]);
      expect(voltes.ocupadaPerUnAltre('v2'), isFalse);
    },
  );
}
