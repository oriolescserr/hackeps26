import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/contracte/model.dart';
import 'package:rodi_vision/informe/regles.dart';
import 'package:rodi_vision/informe/resum.dart';

Pneumatic _roda({double mm = 6, int llanta = 16, int edat = 1}) => Pneumatic(
  flanc: DadesFlanc(
    mida: Mida(amplada: 205, perfil: 55, construccio: 'R', llanta: llanta),
    dot: Dot(setmana: 1, any: 2020, edatAnys: edat),
  ),
  profunditatMm: Profunditat(centre: mm),
);

Vehicle _vehicle(
  Map<Posicio, Pneumatic> rodes, {
  List<Dany> danys = const [],
}) => Vehicle(
  id: '6f1c2a9e-3b4d-4c8e-9a1f-2d3e4f5a6b7c',
  matricula: '1234KLM',
  pneumatics: rodes,
  danys: danys,
);

Map<Posicio, Pneumatic> get _totes => {
  for (final p in Posicio.values) p: _roda(),
};

Resum _resum(Vehicle v) => resumInforme(v, generaInforme(v));

void main() {
  test('tot correcte només amb les quatre rodes fetes i bones', () {
    expect(_resum(_vehicle(_totes)).titol, 'Tot correcte');
    expect(avisFalten(_vehicle(_totes)), isNull);

    final tres = _vehicle(_totes..remove(Posicio.pd));
    expect(_resum(tres).estat, Estat.senseDades);
    expect(avisFalten(tres), 'Falten dades d\'una roda');

    // Dibuix a totes però un flanc per llegir.
    final senseFlanc = _vehicle({
      ..._totes,
      Posicio.pd: const Pneumatic(profunditatMm: Profunditat(centre: 6)),
    });
    expect(_resum(senseFlanc).estat, Estat.senseDades);
    expect(avisFalten(senseFlanc), 'Falten dades d\'una roda');
    expect(avisFalten(_vehicle({})), 'Falten dades de les quatre rodes');
  });

  test('un pneumàtic dolent mana encara que faltin dades', () {
    final v = _vehicle({Posicio.de: _roda(mm: 1.2)});
    expect(_resum(v).estat, Estat.illegal);
    expect(avisFalten(v), 'Falten dades de 3 rodes');
  });

  test('els avisos i els danys també compten', () {
    expect(
      _resum(_vehicle({..._totes, Posicio.de: _roda(edat: 8)})).titol,
      'Cal revisar el cotxe',
    );
    expect(
      _resum(_vehicle({..._totes, Posicio.de: _roda(llanta: 17)})).titol,
      'Cal revisar el cotxe',
    );
    final ambDany = _resum(
      _vehicle(
        _totes,
        danys: const [Dany(zona: 'porta', tipus: 'ratllada')],
      ),
    );
    expect(ambDany.titol, 'Hi ha danys');
    expect(ambDany.detall, endsWith('Hi ha 1 dany apuntat.'));
  });

  test('la marca de cada roda: bé, malament o per completar', () {
    Estat marca(Pneumatic? p) {
      final v = _vehicle({Posicio.de: ?p});
      return estatRoda(p, generaInforme(v).pneumatics[Posicio.de]);
    }

    const senseFlanc = Pneumatic(profunditatMm: Profunditat(centre: 6));
    const dolentSenseFlanc = Pneumatic(profunditatMm: Profunditat(centre: 1));
    expect(marca(_roda()), Estat.correcte);
    expect(marca(_roda(edat: 8)), Estat.canviar);
    expect(marca(senseFlanc), Estat.senseDades);
    expect(marca(dolentSenseFlanc), Estat.illegal);
    expect(marca(null), Estat.senseDades);
  });
}
