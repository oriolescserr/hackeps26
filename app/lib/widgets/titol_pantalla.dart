import 'package:flutter/material.dart';

import '../contracte/model.dart';
import '../core/tema.dart';

/// El títol d'una pantalla de la revisió, amb la matrícula a la dreta.
class TitolPantalla extends StatelessWidget {
  const TitolPantalla(this.titol, {super.key, required this.matricula});

  final String titol;
  final String matricula;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    spacing: 12,
    children: [
      Expanded(
        child: Text(
          titol,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            height: 1.1,
          ),
        ),
      ),
      Text(
        formataMatricula(matricula),
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: 1,
          color: ColorsRodi.secundari,
        ),
      ),
    ],
  );
}
