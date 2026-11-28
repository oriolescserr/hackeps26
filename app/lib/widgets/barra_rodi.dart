import 'package:flutter/material.dart';

import '../core/tema.dart';

/// La capçalera: barra de carbó i la banda de dibuix groga.
class BarraRodi extends StatelessWidget implements PreferredSizeWidget {
  const BarraRodi({super.key, this.titol});

  /// Sense títol hi va el logotip.
  final String? titol;

  static const _alcadaBarra = 44.0;

  @override
  Size get preferredSize =>
      const Size.fromHeight(_alcadaBarra + _BandaDibuix.alcada);

  @override
  Widget build(BuildContext context) => AppBar(
    titleSpacing: Navigator.canPop(context) ? 0 : 18,
    title: switch (titol) {
      final titol? => Text(titol),
      null => Image.asset(
        'assets/logo-vision.png',
        height: 14,
        semanticLabel: 'Rodi Vision',
      ),
    },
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
