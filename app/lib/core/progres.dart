import '../contracte/model.dart';

/// El camí de la revisió, en ordre. Les quatre rodes són un sol pas.
enum Pas {
  matricula('Matrícula'),
  rodes('Les quatre rodes'),
  danys('Coses del cotxe'),
  informe('Informe');

  const Pas(this.nom);

  /// El nom del pas, per al lector de pantalla.
  final String nom;
}

typedef Progres = ({Set<Pas> fets, Pas actual});

/// Una roda és feta quan té alguna dada útil: la mida o la profunditat.
bool rodaFeta(Pneumatic? pneumatic) =>
    pneumatic?.flanc?.mida != null || pneumatic?.profunditatMm?.minima != null;

bool rodesFetes(Vehicle vehicle) =>
    Posicio.values.every((p) => rodaFeta(vehicle.pneumatics[p]));

/// Sense `obert`, el pas actual és el primer que falta: rodes, danys, informe.
Progres progresDe(Vehicle vehicle, {Pas? obert}) {
  final fets = {
    Pas.matricula,
    if (rodesFetes(vehicle)) Pas.rodes,
    if (vehicle.danys.isNotEmpty) Pas.danys,
  };
  return (
    fets: fets,
    actual:
        obert ??
        Pas.values.firstWhere(
          (p) => p != Pas.matricula && !fets.contains(p),
          orElse: () => Pas.informe,
        ),
  );
}
