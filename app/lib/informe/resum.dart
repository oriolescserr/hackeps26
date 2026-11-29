// El que l'informe diu primer: si tot està correcte i si falten dades.

import '../contracte/model.dart';
import '../core/progres.dart';
import 'regles.dart' show totBe;

const titolDanys = 'Hi ha danys';

typedef Resum = ({Estat estat, String titol, String detall});

/// Amb dades per completar no es diu mai que tot està correcte.
Resum resumInforme(Vehicle vehicle, Informe informe) {
  final falten = !rodesFetes(vehicle);
  final avisos = informe.pneumatics.values.any((p) => p.avisos.isNotEmpty);
  final perRevisar = avisos || informe.recomanacions.any((r) => r != totBe);
  final danys = switch (vehicle.danys.length) {
    0 => null,
    1 => 'Hi ha 1 dany apuntat.',
    final n => 'Hi ha $n danys apuntats.',
  };
  final (estat, titol, detall) = switch (informe.estatGeneral) {
    Estat.illegal => (
      Estat.illegal,
      'Cal canviar pneumàtics ara',
      'Estan per sota del mínim legal.',
    ),
    Estat.canviar => (
      Estat.canviar,
      'Cal canviar pneumàtics',
      'El dibuix està massa gastat.',
    ),
    Estat.planificar => (
      Estat.planificar,
      'Cal planificar el canvi',
      'Aviat caldrà canviar pneumàtics.',
    ),
    Estat.correcte when perRevisar => (
      Estat.canviar,
      'Cal revisar el cotxe',
      'El dibuix és correcte, però hi ha avisos.',
    ),
    Estat.correcte when danys != null => (
      Estat.canviar,
      titolDanys,
      falten
          ? 'El dibuix mesurat és correcte.'
          : 'Els pneumàtics estan correctes.',
    ),
    Estat.correcte when !falten => (
      Estat.correcte,
      'Tot correcte',
      'Els quatre pneumàtics estan en bon estat.',
    ),
    Estat.correcte => (
      Estat.senseDades,
      'Revisió incompleta',
      'El que s\'ha mesurat és correcte.',
    ),
    Estat.senseDades => (
      Estat.senseDades,
      'Revisió incompleta',
      'Encara no s\'ha mesurat cap dibuix.',
    ),
  };
  return (estat: estat, titol: titol, detall: [detall, ?danys].join(' '));
}

/// L'avís de dades per completar, o null si les quatre rodes són fetes.
String? avisFalten(Vehicle vehicle) => switch (Posicio.values
    .where((p) => !rodaFeta(vehicle.pneumatics[p]))
    .length) {
  0 => null,
  1 => 'Falten dades d\'una roda',
  4 => 'Falten dades de les quatre rodes',
  final n => 'Falten dades de $n rodes',
};

/// Correcte només si la roda és feta del tot i no té avisos. Un dibuix dolent mana
/// encara que falti el flanc.
Estat estatRoda(Pneumatic? pneumatic, InformePneumatic? informe) =>
    switch (informe?.estat ?? Estat.senseDades) {
      Estat.correcte when informe!.avisos.isNotEmpty => Estat.canviar,
      Estat.correcte when !rodaFeta(pneumatic) => Estat.senseDades,
      final estat => estat,
    };
