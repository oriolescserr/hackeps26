import 'package:flutter/material.dart';

import '../core/progres.dart';
import '../core/tema.dart';
import 'icona_roda.dart';

/// El camí de cercles de la revisió, sota la barra. Només informa: no s'hi navega.
class RailProgres extends StatelessWidget {
  const RailProgres(this.progres, {super.key});

  static const alcada = 72.0;
  static const _icona = 22.0;

  final Progres progres;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.3,
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Progrés de la revisió',
      child: SizedBox(
        height: alcada,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final pas in Pas.values)
                Expanded(child: _Node(pas, progres)),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Un cercle amb la seva etiqueta i mig connector a cada costat.
class _Node extends StatelessWidget {
  const _Node(this.pas, this.progres);

  static const _mida = 40.0;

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
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _connector(_anterior)),
              Container(
                width: _mida,
                height: _mida,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fons,
                  border: Border.all(color: vora, width: 2),
                ),
                child: Center(child: _dibuix(fet && !actual, tracIcona)),
              ),
              Expanded(child: _connector(pas == Pas.values.last ? null : pas)),
            ],
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              pas.etiqueta,
              style: TextStyle(
                color: actual || fet ? ColorsRodi.tinta : ColorsRodi.secundari,
                fontSize: 12,
                fontWeight: actual ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Pas? get _anterior => pas.index == 0 ? null : Pas.values[pas.index - 1];

  /// El tros entre `esquerra` i el pas següent: groc si `esquerra` és fet.
  Widget _connector(Pas? esquerra) => esquerra == null
      ? const SizedBox.shrink()
      : Container(
          height: 3,
          color: progres.fets.contains(esquerra)
              ? ColorsRodi.groc
              : ColorsRodi.linia,
        );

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
