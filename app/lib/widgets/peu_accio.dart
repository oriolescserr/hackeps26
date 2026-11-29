import 'package:flutter/material.dart' hide Text;

import 'easter_egg.dart'; // Easter egg

/// L'acció principal de la pantalla: groga, d'ample sencer i a l'abast del polze.
class PeuAccio extends StatelessWidget {
  const PeuAccio({
    super.key,
    required this.text,
    required this.icona,
    required this.onPressed,
    this.iconaAlFinal = false,
  });

  final String text;
  final IconData icona;
  final VoidCallback? onPressed;

  /// La fletxa d'endavant va darrere del text; la resta d'icones, davant.
  final bool iconaAlFinal;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icona),
        iconAlignment: iconaAlFinal ? IconAlignment.end : IconAlignment.start,
        label: Text(text),
      ),
    ),
  );
}
