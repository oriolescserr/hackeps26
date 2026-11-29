import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/contracte/model.dart';
import 'package:rodi_vision/dades/taller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('desa al mòbil i fa l\'informe', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final taller = Taller(prefs);
    final nou = await taller.desaVehicle(Vehicle.nou('1234KLM'));
    await taller.desaPneumatic(
      nou.id,
      Posicio.de,
      const Pneumatic(profunditatMm: Profunditat(centre: 1.2)),
    );

    // Un taller nou és el que passa en tornar a obrir l'app.
    final reobert = Taller(prefs);
    final trobat = (await reobert.vehicles(matricula: '1234-klm')).single;
    expect(trobat.pneumatics.keys, [Posicio.de]);
    final informe = await reobert.informe(nou.id);
    expect(informe.estatGeneral, Estat.illegal);
    expect(informe.falten, [Posicio.dd, Posicio.pe, Posicio.pd]);
    expect(informe.recomanacions.single, startsWith('Eix davanter'));
  });

  test('les fotos dels danys segueixen la carpeta de l\'app', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final nou = Vehicle.nou('1234KLM');
    await Taller(prefs).desaVehicle(
      Vehicle(
        id: nou.id,
        matricula: nou.matricula,
        danys: const [
          Dany(
            zona: 'Capó',
            tipus: 'Bony',
            origen: 'detector',
            confianca: 0.5,
            foto: '/abans/fotos/dany.jpg',
          ),
          Dany(zona: 'Porta', tipus: 'Ratllada'),
        ],
      ),
    );

    final reobert = Taller(prefs, carpetaFotos: '/ara/fotos');
    final danys = (await reobert.vehicle(nou.id)).danys;
    expect(danys.first.toJson(), {
      'zona': 'Capó',
      'tipus': 'Bony',
      'origen': 'detector',
      'confianca': 0.5,
      'foto': '/ara/fotos/dany.jpg',
    });
    expect(danys.last.foto, isNull);
  });

  test('el vehicle s\'esborra sol al cap d\'un any de registrar-lo', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var ara = DateTime.utc(2026, 11, 28);
    final fotosEsborrades = <String>[];
    final taller = Taller(
      prefs,
      ara: () => ara,
      esborraFotos: (id) async => fotosEsborrades.add(id),
    );
    final v = await taller.desaVehicle(Vehicle.nou('1234KLM'));

    // Tocar-lo no torna a començar el compte.
    ara = DateTime.utc(2027, 6, 1);
    await taller.desaPneumatic(v.id, Posicio.de, const Pneumatic());

    ara = DateTime.utc(2027, 11, 28);
    expect(await taller.vehicles(), hasLength(1));

    ara = DateTime.utc(2027, 11, 29);
    expect(await taller.vehicles(), isEmpty);
    expect(fotosEsborrades, [v.id]);
    expect(await Taller(prefs, ara: () => ara).vehicles(), isEmpty);
  });
}
