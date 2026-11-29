import 'dart:io';

import 'package:flutter/material.dart';

import '../core/tema.dart';

/// Una foto que, tocant-la, s'obre a tota la pantalla per mirar-la bé.
class FotoAmpliable extends StatelessWidget {
  const FotoAmpliable(this.cami, {super.key, required this.child});

  final String cami;

  /// La miniatura que es veu a la pàgina.
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Ampliar la foto',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => _FotoGran(cami),
        ),
      ),
      child: child,
    ),
  );
}

class _FotoGran extends StatelessWidget {
  const _FotoGran(this.cami);

  final String cami;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: ColorsRodi.tinta,
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Tancar la foto',
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.close),
      ),
    ),
    // Amb dos dits s'amplia i es mou.
    body: InteractiveViewer(
      maxScale: 6,
      child: SizedBox.expand(
        child: Image.file(File(cami), fit: BoxFit.contain),
      ),
    ),
  );
}
