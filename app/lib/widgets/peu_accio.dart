import 'package:flutter/material.dart';

/// L'acció principal de la pantalla: groga, d'ample sencer i a l'abast del polze.
class PeuAccio extends StatelessWidget {
  const PeuAccio({
    super.key,
    required this.text,
    required this.icona,
    required this.onPressed,
  });

  final String text;
  final IconData icona;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icona),
        iconAlignment: IconAlignment.end,
        label: Text(text),
      ),
    ),
  );
}
