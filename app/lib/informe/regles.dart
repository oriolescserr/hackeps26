// Nivell 4: de les dades dels quatre pneumàtics a l'informe per al client.
//
// Els llindars de taller (alineació, pressió i edat) cal confirmar-los amb Rodi.

import '../contracte/model.dart';

const _diferenciaAlineacioMm = 1.0;
const _diferenciaPressioMm = 0.8;
const _edatAvisAnys = 6;

/// L'única recomanació quan no cal fer res.
const totBe = 'Tots els pneumàtics estan en bon estat.';

const _eixos = {
  'davanter': [Posicio.de, Posicio.dd],
  'posterior': [Posicio.pe, Posicio.pd],
};

const _gravetat = {
  Estat.senseDades: 0,
  Estat.correcte: 1,
  Estat.planificar: 2,
  Estat.canviar: 3,
  Estat.illegal: 4,
};

enum _Pressio { alta, baixa }

Informe generaInforme(Vehicle vehicle) {
  final p = vehicle.pneumatics;
  final recomanacions = [
    for (final MapEntry(key: nom, value: posicions) in _eixos.entries)
      ..._recomanacionsEix(nom, [for (final pos in posicions) ?p[pos]]),
    if (p.values.any((pn) => _pressio(pn.profunditatMm) != null))
      'Revisar la pressió dels pneumàtics.',
  ];

  final informes = {
    for (final MapEntry(:key, :value) in p.entries)
      key: _informePneumatic(value),
  };
  final falten = [
    for (final pos in Posicio.values)
      if (!p.containsKey(pos)) pos,
  ];
  final estatGeneral = _pitjor(informes.values.map((i) => i.estat));
  if (recomanacions.isEmpty &&
      falten.isEmpty &&
      estatGeneral == Estat.correcte) {
    recomanacions.add(totBe);
  }

  return Informe(
    vehicleId: vehicle.id,
    matricula: vehicle.matricula,
    estatGeneral: estatGeneral,
    pneumatics: informes,
    falten: falten,
    recomanacions: recomanacions,
  );
}

Estat _pitjor(Iterable<Estat> estats) => estats.fold(
  Estat.senseDades,
  (a, b) => _gravetat[b]! > _gravetat[a]! ? b : a,
);

bool _desgastDesigual(Profunditat? prof) {
  final interior = prof?.interior;
  final exterior = prof?.exterior;
  if (interior == null || exterior == null) return false;
  return (interior - exterior).abs() >= _diferenciaAlineacioMm;
}

_Pressio? _pressio(Profunditat? prof) {
  final interior = prof?.interior;
  final centre = prof?.centre;
  final exterior = prof?.exterior;
  if (interior == null || centre == null || exterior == null) return null;
  final menor = interior < exterior ? interior : exterior;
  final major = interior > exterior ? interior : exterior;
  if (centre <= menor - _diferenciaPressioMm) return _Pressio.alta;
  if (centre >= major + _diferenciaPressioMm) return _Pressio.baixa;
  return null;
}

InformePneumatic _informePneumatic(Pneumatic p) {
  final minima = p.profunditatMm?.minima;
  final edat = p.flanc?.dot?.edatAnys;
  return InformePneumatic(
    profunditatMinimaMm: minima,
    estat: estatDeProfunditat(minima),
    avisos: [
      if (_desgastDesigual(p.profunditatMm))
        "Desgast desigual entre l'interior i l'exterior.",
      ...switch (_pressio(p.profunditatMm)) {
        _Pressio.alta => [
          'El centre està més gastat que els costats: pressió massa alta.',
        ],
        _Pressio.baixa => [
          'Els costats estan més gastats que el centre: pressió massa baixa.',
        ],
        null => const <String>[],
      },
      if (edat != null && edat >= _edatAvisAnys)
        "Fabricat fa $edat anys: revisar l'estat de la goma.",
    ],
  );
}

List<String> _recomanacionsEix(String nom, List<Pneumatic> eix) {
  if (eix.isEmpty) return const [];
  final pitjor = _pitjor(
    eix.map((p) => estatDeProfunditat(p.profunditatMm?.minima)),
  );
  final mides = {
    for (final p in eix)
      if (p.flanc?.mida case final mida?)
        (mida.amplada, mida.perfil, mida.llanta),
  };
  return [
    if (pitjor == Estat.illegal)
      'Eix $nom: canviar els dos pneumàtics ara. Estan per sota del mínim legal (1,6 mm).'
    else if (pitjor == Estat.canviar)
      'Eix $nom: canviar els dos pneumàtics.'
    else if (pitjor == Estat.planificar)
      'Eix $nom: planificar el canvi dels pneumàtics aviat.',
    if (eix.any((p) => _desgastDesigual(p.profunditatMm)))
      "Eix $nom: revisar l'alineació.",
    if (mides.length > 1) 'Eix $nom: els dos pneumàtics tenen mides diferents.',
  ];
}
