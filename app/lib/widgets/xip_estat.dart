import 'package:flutter/material.dart';

import '../contracte/model.dart';
import '../core/tema.dart';

/// El semàfor d'un pneumàtic: color, icona i paraula.
class XipEstat extends StatelessWidget {
  const XipEstat(this.estat, {super.key});

  final Estat estat;

  @override
  Widget build(BuildContext context) {
    final a = aspecte(estat);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: a.fons,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 3, 10, 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(a.icona, size: 16, color: a.text),
            const SizedBox(width: 4),
            Text(
              a.paraula.toUpperCase(),
              style: TextStyle(
                color: a.text,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
