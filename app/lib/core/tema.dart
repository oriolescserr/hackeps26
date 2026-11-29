import 'package:flutter/material.dart';

import '../contracte/model.dart';

/// Colors de Rodi.
abstract final class ColorsRodi {
  static const groc = Color(0xFFF6D000);
  static const tinta = Color(0xFF36373A);
  static const fons = Color(0xFFF5F6F6);
  static const secundari = Color(0xFF646569);
  static const linia = Color(0xFFD5D8DE);

  /// Només per a traços i etiquetes sobre carbó.
  static const apagat = Color(0xFFB1B0B0);
  static const tint = Color(0xFFFFFBE0);
}

const fontRodi = 'Fira Sans Condensed';

/// La del mòbil, per al text secundari: dades, explicacions i ajudes. La de Rodi
/// queda per als títols, les seccions, els botons i les mides grans. On no hi ha
/// Roboto, surt la que posi el sistema.
const fontSistema = 'Roboto';

const estilSistema = TextStyle(fontFamily: fontSistema);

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

/// Les pantalles canvien a l'instant, sense desplaçament ni fosa.
class _SenseTransicio extends PageTransitionsBuilder {
  const _SenseTransicio();

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Duration get reverseTransitionDuration => Duration.zero;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}

ThemeData temaRodi() {
  final esquema =
      ColorScheme.fromSeed(
        seedColor: ColorsRodi.groc,
        primary: ColorsRodi.groc,
        onPrimary: ColorsRodi.tinta,
        surface: ColorsRodi.fons,
        onSurface: ColorsRodi.tinta,
      ).copyWith(
        // La resta de tons que Material derivaria de la llavor (olivosos).
        onSurfaceVariant: ColorsRodi.secundari,
        outline: ColorsRodi.secundari,
        outlineVariant: ColorsRodi.linia,
        secondaryContainer: ColorsRodi.tint,
        onSecondaryContainer: ColorsRodi.tinta,
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: Colors.white,
        surfaceContainer: Colors.white,
        surfaceContainerHigh: Colors.white,
        surfaceContainerHighest: ColorsRodi.fons,
        surfaceTint: Colors.transparent,
      );
  final radi = BorderRadius.circular(8);
  final forma = RoundedRectangleBorder(borderRadius: radi);
  const textBoto = TextStyle(
    fontFamily: fontRodi,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.75,
  );
  return ThemeData(
    colorScheme: esquema,
    fontFamily: fontRodi,
    scaffoldBackgroundColor: ColorsRodi.fons,
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final plataforma in TargetPlatform.values)
          plataforma: const _SenseTransicio(),
      },
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: ColorsRodi.tinta,
      foregroundColor: Colors.white,
      toolbarHeight: 44,
      centerTitle: false,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: fontRodi,
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ColorsRodi.groc,
        foregroundColor: ColorsRodi.tinta,
        minimumSize: const Size.fromHeight(52),
        shape: forma,
        textStyle: textBoto,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ColorsRodi.tinta,
        minimumSize: const Size.fromHeight(48),
        side: const BorderSide(color: ColorsRodi.groc, width: 2),
        shape: forma,
        textStyle: textBoto,
      ),
    ),
    // El groc sobre blanc no es llegeix: els botons de text van en tinta.
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: ColorsRodi.tinta),
    ),
    listTileTheme: const ListTileThemeData(
      subtitleTextStyle: TextStyle(
        fontFamily: fontSistema,
        fontSize: 13,
        color: ColorsRodi.secundari,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      contentTextStyle: TextStyle(fontFamily: fontSistema, color: Colors.white),
    ),
    dialogTheme: const DialogThemeData(
      contentTextStyle: TextStyle(
        fontFamily: fontSistema,
        fontSize: 14,
        color: ColorsRodi.tinta,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 2,
      shadowColor: ColorsRodi.tinta.withValues(alpha: 0.35),
      shape: forma,
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: radi),
      enabledBorder: OutlineInputBorder(
        borderRadius: radi,
        borderSide: const BorderSide(color: ColorsRodi.linia),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radi,
        borderSide: const BorderSide(color: ColorsRodi.tinta, width: 2),
      ),
      floatingLabelStyle: const TextStyle(color: ColorsRodi.tinta),
      filled: true,
      fillColor: Colors.white,
      helperStyle: estilSistema,
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: ColorsRodi.tinta,
    ),
  );
}
