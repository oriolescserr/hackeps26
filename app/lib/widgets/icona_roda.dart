import 'dart:math';

import 'package:flutter/material.dart';

/// Una roda de cotxe vista de cara: pneumàtic amb dibuix i llanta de cinc radis.
/// Es fa servir com una `Icon`, que no en té cap que ho sembli.
class IconaRoda extends StatelessWidget {
  const IconaRoda({super.key, required this.color, this.size = 24});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _PintaRoda(color));
}

class _PintaRoda extends CustomPainter {
  const _PintaRoda(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Es dibuixa en una graella de 24 amb l'origen al centre.
    canvas.scale(size.width / 24, size.height / 24);
    canvas.translate(12, 12);
    final ple = Paint()..color = color;
    Paint trac(double gruix) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = gruix;

    Path cercle(double radi) =>
        Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: radi));

    var goma = Path.combine(
      PathOperation.difference,
      cercle(11.6),
      cercle(7.8),
    );
    // Els solcs del dibuix, que mosseguen la vora de fora.
    final solc = Path()..addRect(const Rect.fromLTRB(-0.6, -12, 0.6, -9.8));
    for (var i = 0; i < 12; i++) {
      final gir = Matrix4.rotationZ(i * pi / 6).storage;
      goma = Path.combine(PathOperation.difference, goma, solc.transform(gir));
    }
    canvas.drawPath(goma, ple);

    // La llanta: cèrcol, cinc radis i el centre.
    canvas.drawCircle(Offset.zero, 5.6, trac(1.4));
    for (var i = 0; i < 5; i++) {
      final a = i * 2 * pi / 5 - pi / 2;
      canvas.drawLine(Offset.zero, Offset(cos(a), sin(a)) * 5.4, trac(1.7));
    }
    canvas.drawCircle(Offset.zero, 2.1, ple);
  }

  @override
  bool shouldRepaint(_PintaRoda anterior) => anterior.color != color;
}

/// El flanc: el pneumàtic de costat, amb una banda ampla de goma i les lletres
/// gravades en arc, que és el que es fotografia.
class IconaFlanc extends StatelessWidget {
  const IconaFlanc({super.key, required this.color, this.size = 24});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _PintaFlanc(color));
}

class _PintaFlanc extends CustomPainter {
  const _PintaFlanc(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // La mateixa graella de 24 que la roda.
    canvas.scale(size.width / 24, size.height / 24);
    canvas.translate(12, 12);

    Path cercle(double radi) =>
        Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: radi));

    var goma = Path.combine(
      PathOperation.difference,
      cercle(11.6),
      cercle(5.2),
    );
    // Les lletres: cinc blocs buidats a l'arc de dalt i tres al de baix.
    final lletra = Path()..addRect(const Rect.fromLTRB(-0.9, -10, 0.9, -7));
    for (final graus in const [-52, -26, 0, 26, 52, 154, 180, 206]) {
      final gir = Matrix4.rotationZ(graus * pi / 180).storage;
      goma = Path.combine(
        PathOperation.difference,
        goma,
        lletra.transform(gir),
      );
    }
    canvas.drawPath(goma, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PintaFlanc anterior) => anterior.color != color;
}

/// El dibuix: la banda de rodament tallada, amb la serra que fan els tres solcs
/// centrals, que és on es mesura la profunditat.
class IconaDibuix extends StatelessWidget {
  const IconaDibuix({super.key, required this.color, this.size = 24});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _PintaDibuix(color));
}

class _PintaDibuix extends CustomPainter {
  const _PintaDibuix(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // La mateixa graella de 24 que la roda.
    canvas.scale(size.width / 24, size.height / 24);
    canvas.translate(12, 12);

    // La goma, amb les espatlles arrodonides.
    var goma = Path()
      ..addRRect(
        RRect.fromRectAndCorners(
          const Rect.fromLTRB(-11.5, -6.5, 11.5, 6.5),
          topLeft: const Radius.circular(3),
          topRight: const Radius.circular(3),
        ),
      );
    for (final x in const [-5.6, 0.0, 5.6]) {
      final solc = Path()..addRect(Rect.fromLTRB(x - 1.3, -7, x + 1.3, 1.5));
      goma = Path.combine(PathOperation.difference, goma, solc);
    }
    canvas.drawPath(goma, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PintaDibuix anterior) => anterior.color != color;
}
