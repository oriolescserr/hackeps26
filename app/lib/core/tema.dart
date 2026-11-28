import 'package:flutter/material.dart';

import '../contracte/model.dart';

/// Colors de Rodi (skills/rodi-visual/rodi.css).
abstract final class ColorsRodi {
  static const groc = Color(0xFFF6D000);
  static const tinta = Color(0xFF36373A);
  static const fons = Color(0xFFF5F6F6);
  static const secundari = Color(0xFF646569);
  static const linia = Color(0xFFD5D8DE);
}

/// Cada estat porta color, icona i paraula: es llegeix amb sol i amb daltonisme.
typedef AspecteEstat = ({
  Color fons,
  Color text,
  IconData icona,
  String paraula,
});

AspecteEstat aspecte(Estat estat) => switch (estat) {
  Estat.correcte => (
    fons: const Color(0xFFE3F4EA),
    text: const Color(0xFF1D7A46),
    icona: Icons.check_circle,
    paraula: 'Correcte',
  ),
  Estat.planificar => (
    fons: const Color(0xFFFFF3A8),
    text: const Color(0xFF5C4D00),
    icona: Icons.schedule,
    paraula: 'Planificar',
  ),
  Estat.canviar => (
    fons: const Color(0xFFFFEBDE),
    text: const Color(0xFFA34100),
    icona: Icons.warning_rounded,
    paraula: 'Canviar',
  ),
  Estat.illegal => (
    fons: const Color(0xFFFDE7E5),
    text: const Color(0xFFB3231B),
    icona: Icons.cancel,
    paraula: 'Il·legal',
  ),
  Estat.senseDades => (
    fons: ColorsRodi.fons,
    text: ColorsRodi.secundari,
    icona: Icons.help_outline,
    paraula: 'Falta',
  ),
};

ThemeData temaRodi() {
  final esquema = ColorScheme.fromSeed(
    seedColor: ColorsRodi.groc,
    primary: ColorsRodi.groc,
    onPrimary: ColorsRodi.tinta,
    surface: ColorsRodi.fons,
    onSurface: ColorsRodi.tinta,
  );
  final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  return ThemeData(
    colorScheme: esquema,
    scaffoldBackgroundColor: ColorsRodi.fons,
    appBarTheme: const AppBarTheme(
      backgroundColor: ColorsRodi.tinta,
      foregroundColor: Colors.white,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ColorsRodi.groc,
        foregroundColor: ColorsRodi.tinta,
        minimumSize: const Size.fromHeight(52),
        shape: forma,
        textStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ColorsRodi.tinta,
        minimumSize: const Size.fromHeight(48),
        side: const BorderSide(color: ColorsRodi.groc, width: 2),
        shape: forma,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      shape: forma,
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      filled: true,
      fillColor: Colors.white,
    ),
  );
}
