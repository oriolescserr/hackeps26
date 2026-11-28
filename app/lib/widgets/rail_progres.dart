import 'package:flutter/material.dart';

import '../core/progres.dart';
import '../core/tema.dart';
import 'icona_roda.dart';

/// El camí de cercles de la revisió, sota la barra. Només informa: no s'hi navega.
class RailProgres extends StatelessWidget {
  const RailProgres(this.progres, {super.key});

  static const alcada = 44.0;
  static const _icona = 18.0;

  /// El mateix marge que el text de les pantalles: el camí hi arriba just.
  static const _marge = 18.0;

  final Progres progres;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: 'Progrés de la revisió',
    child: SizedBox(
      height: alcada,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(_marge, 8, _marge, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final pas in Pas.values) ...[
              if (pas.index > 0)
                Expanded(child: _Connector(Pas.values[pas.index - 1], progres)),
              _Node(pas, progres),
            ],
          ],
        ),
      ),
    ),
  );
}

/// El tros entre `esquerra` i el pas següent: groc si `esquerra` és fet.
class _Connector extends StatelessWidget {
  const _Connector(this.esquerra, this.progres);

  final Pas esquerra;
  final Progres progres;

  @override
  Widget build(BuildContext context) => Container(
    height: 3,
    margin: const EdgeInsets.only(top: (_Node._mida - 3) / 2),
    color: progres.fets.contains(esquerra) ? ColorsRodi.groc : ColorsRodi.linia,
  );
}

/// Un cercle. El nom del pas només el sent el lector de pantalla.
class _Node extends StatelessWidget {
  const _Node(this.pas, this.progres);

  static const _mida = 32.0;

  final Pas pas;
  final Progres progres;

  @override
  Widget build(BuildContext context) {
    final fet = progres.fets.contains(pas);
    final actual = progres.actual == pas;
    final (fons, vora, tracIcona) = actual
        ? (ColorsRodi.groc, ColorsRodi.groc, ColorsRodi.tinta)
        : fet
        ? (ColorsRodi.groc, ColorsRodi.groc, ColorsRodi.tinta)
        : (Colors.white, ColorsRodi.linia, ColorsRodi.secundari);
    final estat = actual
        ? (fet ? 'pas actual, fet' : 'pas actual')
        : (fet ? 'fet' : 'pendent');
    return Semantics(
      label: '${pas.nom}: $estat',
      excludeSemantics: true,
      child: Container(
        width: _mida,
        height: _mida,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: fons,
          border: Border.all(color: vora, width: 2),
        ),
        child: Center(child: _dibuix(fet && !actual, tracIcona)),
      ),
    );
  }

  /// La marca de fet o, si no, la icona del pas.
  Widget _dibuix(bool marca, Color color) {
    if (!marca && pas == Pas.rodes) {
      return IconaRoda(color: color, size: RailProgres._icona);
    }
    final icona = marca
        ? Icons.check_rounded
        : switch (pas) {
            Pas.matricula => Icons.pin,
            Pas.informe => Icons.description_outlined,
            _ => Icons.photo_camera_outlined,
          };
    return Icon(icona, size: RailProgres._icona, color: color);
  }
}
