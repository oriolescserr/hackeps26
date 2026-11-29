import 'package:flutter/material.dart' hide Text;

import '../contracte/model.dart';
import '../core/tema.dart';
import 'easter_egg.dart'; // Easter egg

/// El títol d'una pantalla de la revisió, amb la matrícula a la dreta. Sempre fa
/// una línia: si no hi cap, la lletra s'encongeix.
class TitolPantalla extends StatelessWidget {
  const TitolPantalla(this.titol, {super.key, required this.matricula});

  final String titol;
  final String matricula;

  static const _mida = 26.0;
  static const _estil = TextStyle(
    fontSize: _mida,
    fontWeight: FontWeight.w700,
    height: 1.1,
  );

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    spacing: 12,
    children: [
      Expanded(
        child: LayoutBuilder(
          builder: (context, limits) => Text(
            textEgg(context, titol), // Easter egg
            maxLines: 1,
            softWrap: false,
            style: _estil.copyWith(
              fontSize: _midaQueCap(context, limits.maxWidth),
            ),
            // L'alçada i la línia de base no canvien encara que la lletra sí.
            strutStyle: const StrutStyle(
              fontSize: _mida,
              height: 1.1,
              forceStrutHeight: true,
            ),
          ),
        ),
      ),
      Text(
        formataMatricula(matricula),
        style: const TextStyle(
          fontFamily: fontSistema,
          fontSize: 17,
          fontWeight: FontWeight.w500,
          letterSpacing: 1,
          color: ColorsRodi.secundari,
        ),
      ),
    ],
  );

  double _midaQueCap(BuildContext context, double ample) {
    final pintor = TextPainter(
      text: TextSpan(
        text: textEgg(context, titol), // Easter egg
        style: DefaultTextStyle.of(context).style.merge(_estil),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final sencer = pintor.width;
    pintor.dispose();
    // Un punt de marge perquè l'arrodoniment no el talli.
    return sencer <= ample ? _mida : _mida * (ample - 1) / sencer;
  }
}
