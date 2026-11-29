import 'package:flutter/material.dart' hide Text;

import '../contracte/model.dart';
import '../core/tema.dart';
import 'easter_egg.dart'; // Easter egg

/// Una línia curta sobre fons vermell suau, amb icona.
class AvisError extends StatelessWidget {
  const AvisError(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final a = aspecte(Estat.illegal);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: a.fons,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          spacing: 8,
          children: [
            Icon(Icons.error_outline, size: 20, color: a.text),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontFamily: fontSistema,
                  fontSize: 14,
                  color: a.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
