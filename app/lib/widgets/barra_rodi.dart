import 'package:flutter/material.dart';

import '../core/tema.dart';

/// La capçalera de totes les pantalles: barra de carbó amb el logotip i la banda de
/// dibuix groga. El títol de cada pantalla va al cos.
class BarraRodi extends StatelessWidget implements PreferredSizeWidget {
  const BarraRodi({super.key, this.accions, this.onInici});

  /// Els botons de la dreta.
  final List<Widget>? accions;

  /// Què fa tocar el logotip. Null torna a l'inici sense més; les pantalles amb
  /// dades per desar hi posen el seu camí.
  final VoidCallback? onInici;

  static const _alcadaBarra = 44.0;

  @override
  Size get preferredSize =>
      const Size.fromHeight(_alcadaBarra + _BandaDibuix.alcada);

  @override
  Widget build(BuildContext context) => AppBar(
    // La ruta d'aquesta pantalla, no el navegador: també es redibuixa tapada.
    titleSpacing: (ModalRoute.of(context)?.canPop ?? false) ? 0 : 18,
    // El logotip porta a l'inici. L'àrea de toc és tota l'alçada de la barra.
    title: Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap:
            onInici ??
            () => Navigator.of(context).popUntil((ruta) => ruta.isFirst),
        child: SizedBox(
          height: _alcadaBarra,
          child: Align(
            widthFactor: 1,
            child: Image.asset(
              'assets/logo-vision.png',
              height: 14,
              semanticLabel: 'Rodi Vision',
            ),
          ),
        ),
      ),
    ),
    actions: accions,
    bottom: const PreferredSize(
      preferredSize: Size.fromHeight(_BandaDibuix.alcada),
      child: _BandaDibuix(),
    ),
  );
}

/// La banda de dibuix de pneumàtic (`.tread` a rodi.css).
class _BandaDibuix extends StatelessWidget {
  const _BandaDibuix();

  static const alcada = 5.0;

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: alcada,
    width: double.infinity,
    child: CustomPaint(painter: _PintorDibuix()),
  );
}

class _PintorDibuix extends CustomPainter {
  const _PintorDibuix();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final groc = Paint()..color = ColorsRodi.groc;
    final h = size.height;
    for (var x = 0.0; x < size.width; x += 16) {
      canvas.drawPath(
        Path()..addPolygon([
          Offset(x, 0),
          Offset(x + 5, 0),
          Offset(x + 10, h),
          Offset(x + 5, h),
        ], true),
        groc,
      );
    }
  }

  @override
  bool shouldRepaint(_PintorDibuix oldDelegate) => false;
}
