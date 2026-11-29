import 'dart:math';

import 'package:flutter/material.dart';

import '../core/tema.dart';
import 'icona_roda.dart';

/// Un tac en espiga de la petjada d'un pneumàtic.
/// El tac fa `pas` de llarg i `alt` d'alçada, centrat a `y = 0`, i apunta endavant.
Path tacPetjada(double alt, double pas) {
  final h = alt / 2;
  final tac = Path();
  for (final costat in const [-1, 1]) {
    tac
      ..moveTo(pas * .4, costat * h * .12)
      ..lineTo(pas * .95, costat * h * .12)
      ..lineTo(pas * .55, costat * h)
      ..lineTo(0, costat * h)
      ..close();
  }
  return tac;
}

/// La càrrega de Rodi Vision: una roda que avança tant com avança la feina i deixa la
/// petjada al seu darrere. `avanc` va de 0 a 1 i és la feina feta de debò.
class RodaRodant extends StatefulWidget {
  const RodaRodant({super.key, required this.avanc});

  final double avanc;

  static const alcada = 44.0;

  @override
  State<RodaRodant> createState() => _RodaRodantState();
}

class _RodaRodantState extends State<RodaRodant>
    with SingleTickerProviderStateMixin {
  /// Mentre espera el pròxim pas, la roda patina al lloc.
  late final _patina = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  /// Si surt més feina, la roda no torna enrere.
  late double _mes = widget.avanc;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _patina.stop();
    } else if (!_patina.isAnimating) {
      _patina.repeat();
    }
  }

  @override
  void didUpdateWidget(RodaRodant anterior) {
    super.didUpdateWidget(anterior);
    _mes = max(_mes, widget.avanc);
  }

  @override
  void dispose() {
    _patina.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quieta = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'Llegint',
      value: '${(_mes * 100).round()} %',
      child: RepaintBoundary(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: ColoredBox(
            color: ColorsRodi.tinta,
            child: SizedBox(
              height: RodaRodant.alcada,
              child: LayoutBuilder(
                builder: (context, espai) {
                  const mida = 34.0;
                  final cursa = espai.maxWidth - mida - 10;
                  return TweenAnimationBuilder(
                    tween: Tween(begin: 0.0, end: _mes.clamp(0, 1).toDouble()),
                    duration: quieta
                        ? Duration.zero
                        : const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, avanc, _) => Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _Petjada(5 + avanc * cursa + mida / 2),
                          ),
                        ),
                        Positioned(
                          left: 5 + avanc * cursa,
                          top: (RodaRodant.alcada - mida) / 2,
                          child: AnimatedBuilder(
                            animation: _patina,
                            // El gir del camí fet, més el de patinar.
                            builder: (context, roda) => Transform.rotate(
                              angle:
                                  avanc * cursa / (mida / 2) +
                                  _patina.value * 2 * pi,
                              child: roda,
                            ),
                            child: const DecoratedBox(
                              decoration: BoxDecoration(
                                color: ColorsRodi.tinta,
                                shape: BoxShape.circle,
                              ),
                              child: IconaRoda(color: Colors.white, size: mida),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Petjada extends CustomPainter {
  const _Petjada(this.fins);
  final double fins;

  @override
  void paint(Canvas canvas, Size size) {
    const pas = 13.0;
    final tac = tacPetjada(22, pas);
    void pinta(Color color) {
      final ple = Paint()..color = color;
      for (var x = 4.0; x < size.width; x += pas) {
        canvas.drawPath(tac.shift(Offset(x, size.height / 2)), ple);
      }
    }

    // El camí que queda, gairebé invisible; el fet, en groc.
    pinta(Colors.white.withValues(alpha: .07));
    canvas.clipRect(Rect.fromLTWH(0, 0, fins, size.height));
    pinta(ColorsRodi.groc);
  }

  @override
  bool shouldRepaint(_Petjada anterior) => anterior.fins != fins;
}

/// Una roda petita que gira: l'espera d'una sola dada.
class RodaGirant extends StatefulWidget {
  const RodaGirant({super.key, required this.color, this.size = 24});

  final Color color;
  final double size;

  @override
  State<RodaGirant> createState() => _RodaGirantState();
}

class _RodaGirantState extends State<RodaGirant>
    with SingleTickerProviderStateMixin {
  late final _gir = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _gir.stop() : _gir.repeat();
  }

  @override
  void dispose() {
    _gir.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: RotationTransition(
      turns: _gir,
      child: IconaRoda(color: widget.color, size: widget.size),
    ),
  );
}
