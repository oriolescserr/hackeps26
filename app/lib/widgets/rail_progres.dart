import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/progres.dart';
import '../core/tema.dart';
import 'icona_roda.dart';

/// El camí de cercles de la revisió, a dalt del contingut: marxa amb el scroll.
/// Tocar un cercle porta a aquell pas. Els marges laterals els posa la llista.
///
/// Cada pantalla en té un de propi, així que s'anima des de l'últim camí que
/// s'ha vist: primer s'omple el tros de línia i després el cercle canvia de color.
class RailProgres extends StatefulWidget {
  const RailProgres(this.progres, {super.key, this.onPas});

  static const alcada = 44.0;
  static const _icona = 18.0;
  static const _durada = Duration(milliseconds: 600);

  /// Abans d'obrir cap vehicle només hi ha la matrícula.
  static const Progres _inici = (fets: {Pas.matricula}, actual: Pas.matricula);

  static Progres _vist = _inici;

  final Progres progres;

  /// S'ha tocat el cercle d'un pas. Cada pantalla decideix com anar-hi.
  final ValueChanged<Pas>? onPas;

  @override
  State<RailProgres> createState() => _RailProgresState();
}

class _RailProgresState extends State<RailProgres>
    with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(
    vsync: this,
    duration: RailProgres._durada,
    value: 1,
  );
  late Progres _abans = widget.progres;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // També torna a passar quan es tanca la pantalla que el tapava.
    _anima();
  }

  @override
  void didUpdateWidget(RailProgres anterior) {
    super.didUpdateWidget(anterior);
    _anima();
  }

  void _anima() {
    // Tapat per una altra pantalla no es veu: esperar que torni.
    if (!(ModalRoute.isCurrentOf(context) ?? true)) return;
    final vist = RailProgres._vist;
    final ara = widget.progres;
    if (vist.actual == ara.actual && setEquals(vist.fets, ara.fets)) return;
    _abans = vist;
    RailProgres._vist = ara;
    if (MediaQuery.disableAnimationsOf(context)) {
      _anim.value = 1;
    } else {
      _anim.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: 'Progrés de la revisió',
    child: SizedBox(
      height: RailProgres.alcada,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: AnimatedBuilder(
              animation: _anim,
              builder: (context, _) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final pas in Pas.values) ...[
                    if (pas.index > 0)
                      Expanded(
                        child: _Connector(
                          Pas.values[pas.index - 1],
                          abans: _abans,
                          ara: widget.progres,
                          t: _anim.value,
                        ),
                      ),
                    _Node(
                      pas,
                      abans: _abans,
                      ara: widget.progres,
                      t: _anim.value,
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Zones de toc de 44 px, més grans que els cercles.
          if (widget.onPas case final onPas?)
            for (final pas in Pas.values)
              Align(
                alignment: Alignment(
                  -1 + 2 * pas.index / (Pas.values.length - 1),
                  0,
                ),
                child: Semantics(
                  button: true,
                  label: 'Anar a ${pas.nom}',
                  child: GestureDetector(
                    key: ValueKey(pas),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onPas(pas),
                    child: const SizedBox.square(dimension: RailProgres.alcada),
                  ),
                ),
              ),
        ],
      ),
    ),
  );
}

/// El tros de `t` que va d'`inici` a `fi`, de 0 a 1.
double _tram(
  double t,
  double inici,
  double fi, [
  Curve corba = Curves.linear,
]) => corba.transform(((t - inici) / (fi - inici)).clamp(0.0, 1.0));

/// El tros entre `esquerra` i el pas següent. El groc és un sol tram, des del
/// principi fins on s'és: no s'encén un tros més endavant ni es deixa un forat
/// al mig. Les rodones i el ratllat dels passos saltats van a part.
class _Connector extends StatelessWidget {
  const _Connector(
    this.esquerra, {
    required this.abans,
    required this.ara,
    required this.t,
  });

  final Pas esquerra;
  final Progres abans;
  final Progres ara;
  final double t;

  @override
  Widget build(BuildContext context) {
    // La posició al camí creix d'un pas a l'altre, així el groc s'allarga
    // seguit i, en tornar enrere, s'escurça pel final.
    final pos =
        abans.actual.index +
        (ara.actual.index - abans.actual.index) *
            _tram(t, 0, 0.55, Curves.easeInOutCubic);
    final ple = (pos - esquerra.index).clamp(0.0, 1.0);
    return Container(
      height: 3,
      margin: const EdgeInsets.only(top: (_Node._mida - 3) / 2),
      color: ColorsRodi.linia,
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: ple,
        heightFactor: 1,
        child: const ColoredBox(color: ColorsRodi.groc),
      ),
    );
  }
}

typedef _Aspecte = ({
  Color fons,
  Color vora,
  Color trac,
  bool marca,
  bool ratllat,
});

/// Un cercle. El nom del pas només el sent el lector de pantalla.
class _Node extends StatelessWidget {
  const _Node(
    this.pas, {
    required this.abans,
    required this.ara,
    required this.t,
  });

  static const _mida = 32.0;

  final Pas pas;
  final Progres abans;
  final Progres ara;
  final double t;

  _Aspecte _aspecte(Progres progres) {
    final fet = progres.fets.contains(pas);
    final actual = progres.actual == pas;
    if (pasSaltat(pas, progres)) {
      return (
        fons: Colors.white,
        vora: ColorsRodi.groc,
        trac: ColorsRodi.tinta,
        marca: false,
        ratllat: true,
      );
    }
    return fet || actual
        ? (
            fons: ColorsRodi.groc,
            vora: ColorsRodi.groc,
            trac: ColorsRodi.tinta,
            marca: !actual,
            ratllat: false,
          )
        : (
            fons: Colors.white,
            vora: ColorsRodi.linia,
            trac: ColorsRodi.secundari,
            marca: false,
            ratllat: false,
          );
  }

  @override
  Widget build(BuildContext context) {
    final fet = ara.fets.contains(pas);
    final actual = ara.actual == pas;
    final estat = actual
        ? (fet ? 'pas actual, fet' : 'pas actual')
        : (fet ? 'fet' : (pasSaltat(pas, ara) ? 'incomplet' : 'pendent'));

    final de = _aspecte(abans);
    final a = _aspecte(ara);
    final color = _tram(t, 0.35, 0.9, Curves.easeInOut);

    // Si la icona canvia, la vella s'esvaeix i després entra la nova.
    final canviaDibuix = de.marca != a.marca;
    final surt = canviaDibuix && t < 0.55;
    final opacitat = !canviaDibuix
        ? 1.0
        : surt
        ? 1 - _tram(t, 0.3, 0.55, Curves.easeIn)
        : _tram(t, 0.55, 0.9, Curves.easeOut);

    // El ratllat del color de fons apareix o marxa amb el color del cercle.
    final ratllat = (de.ratllat ? 1 - color : 0.0) + (a.ratllat ? color : 0.0);

    return Semantics(
      label: '${pas.nom}: $estat',
      excludeSemantics: true,
      child: Container(
        width: _mida,
        height: _mida,
        foregroundDecoration: ratllat > 0 ? _Ratlles(ratllat) : null,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Color.lerp(de.fons, a.fons, color),
          border: Border.all(
            color: Color.lerp(de.vora, a.vora, color)!,
            width: 2,
          ),
        ),
        child: Center(
          child: Opacity(
            opacity: opacitat,
            child: _dibuix(
              surt ? de.marca : a.marca,
              Color.lerp(de.trac, a.trac, color)!,
            ),
          ),
        ),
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
            _ => Icons.threesixty,
          };
    return Icon(icona, size: RailProgres._icona, color: color);
  }
}

/// El contorn d'un pas saltat: groc i color de fons, alternats.
class _Ratlles extends Decoration {
  const _Ratlles(this.opacitat);

  final double opacitat;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _PintaRatlles(opacitat);
}

class _PintaRatlles extends BoxPainter {
  _PintaRatlles(this.opacitat);

  static const _trams = 10;

  final double opacitat;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final cercle = (offset & configuration.size!).deflate(1);
    final pinzell = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    const tros = 2 * math.pi / _trams;
    for (var i = 0; i < _trams; i++) {
      final inici = i * tros;
      pinzell.color = ColorsRodi.groc.withValues(alpha: opacitat);
      canvas.drawArc(cercle, inici, tros / 2, false, pinzell);
      pinzell.color = ColorsRodi.fons.withValues(alpha: opacitat);
      canvas.drawArc(cercle, inici + tros / 2, tros / 2, false, pinzell);
    }
  }
}
