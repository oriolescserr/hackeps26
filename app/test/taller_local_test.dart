import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/contracte/model.dart';
import 'package:rodi_vision/dades/taller_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('sense servidor: desa al mòbil i fa l\'informe', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final taller = TallerLocal(prefs);
    final nou = await taller.desaVehicle(Vehicle.nou('1234KLM'));
    await taller.desaPneumatic(
      nou.id,
      Posicio.de,
      const Pneumatic(profunditatMm: Profunditat(centre: 1.2)),
    );

    // Un taller nou és el que passa en tornar a obrir l'app.
    final reobert = TallerLocal(prefs);
    final trobat = (await reobert.vehicles(matricula: '1234-klm')).single;
    expect(trobat.pneumatics.keys, [Posicio.de]);
    final informe = await reobert.informe(nou.id);
    expect(informe.estatGeneral, Estat.illegal);
    expect(informe.falten, [Posicio.dd, Posicio.pe, Posicio.pd]);
    expect(informe.recomanacions.single, startsWith('Eix davanter'));
  });
}
