import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../contracte/model.dart';
import '../../core/tema.dart';
import '../../dades/arxiu_fotos.dart';
import '../../flanc/desenrotlla.dart';
import '../../flanc/preparador_imatge.dart';
import '../roda/controlador_roda.dart';
import 'controlador_linies.dart';

/// Després de la foto del flanc: el recepcionista passa el dit per sobre del text (la
/// mida, el DOT) i, en deixar-lo anar, l'app el redreça i el llegeix. Torna true amb
/// FET, o null si se surt enrere.
class PantallaLinies extends StatefulWidget {
  const PantallaLinies({
    super.key,
    required this.camiFoto,
    required this.roda,
    this.eines = const EinesFoto(),
  });

  final String camiFoto;
  final ControladorRoda roda;
  final EinesFoto eines;

  @override
  State<PantallaLinies> createState() => _PantallaLiniesState();
}

class _PantallaLiniesState extends State<PantallaLinies> {
  final _c = ControladorLinies();
  FotoBase? _base;
  bool _llegint = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.eines
        .base(widget.camiFoto)
        .then(
          (base) => mounted ? setState(() => _base = base) : null,
          onError: (Object e) {
            debugPrint('Error obrint la foto: $e');
            if (mounted) {
              setState(() => _error = "No s'ha pogut obrir la foto.");
            }
          },
        );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _acaba(FotoBase base) async {
    final arc = _c.acaba(max(base.ample, base.alt));
    if (arc == null) return;
    setState(() {
      _llegint = true;
      _error = null;
    });
    try {
      final franges = await widget.eines.franges(base, arc);
      final marca = DateTime.now().millisecondsSinceEpoch;
      unawaited(
        arxivaFoto(
          franges.first,
          '${widget.roda.posicio.codi}_${marca}_linia.jpg',
        ),
      );
      await widget.roda.afegeixFoto(
        widget.camiFoto,
        franges: franges,
        sencera: false,
      );
    } on Exception catch (e) {
      debugPrint('Error llegint la línia: $e');
      if (mounted) {
        setState(() => _error = "No s'ha pogut llegir. Torneu-ho a provar.");
      }
    } finally {
      if (mounted) setState(() => _llegint = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_llegint,
    child: Scaffold(
      backgroundColor: ColorsRodi.tinta,
      appBar: AppBar(title: const Text('LLEGIR EL FLANC')),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(
              'Passeu el dit per sobre del text, de principi a fi. Primer la '
              'mida i després el DOT.',
              style: TextStyle(color: Colors.white, fontSize: 15),
            ),
          ),
          Expanded(
            child: switch (_base) {
              final base? => LayoutBuilder(
                builder: (context, espai) => _foto(base, espai.biggest),
              ),
              null when _error == null => const Center(
                child: CircularProgressIndicator(),
              ),
              null => const SizedBox.shrink(),
            },
          ),
          ListenableBuilder(
            listenable: widget.roda,
            builder: (context, _) => _Peu(
              roda: widget.roda,
              llegint: _llegint,
              error: _error ?? widget.roda.error,
              onFet: _llegint ? null : () => Navigator.of(context).pop(true),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _foto(FotoBase base, Size espai) {
    final escala = min(espai.width / base.ample, espai.height / base.alt);
    final mida = Size(base.ample * escala, base.alt * escala);
    Punt punt(Offset o) => (x: o.dx / escala, y: o.dy / escala);
    return Center(
      child: SizedBox.fromSize(
        size: mida,
        child: GestureDetector(
          // Tot el traç compta, des d'on s'ha posat el dit.
          onPanDown: _llegint ? null : (d) => _c.comenca(punt(d.localPosition)),
          onPanUpdate: _llegint ? null : (d) => _c.mou(punt(d.localPosition)),
          onPanEnd: _llegint ? null : (_) => unawaited(_acaba(base)),
          child: Stack(
            children: [
              Image.file(
                File(base.cami),
                width: mida.width,
                height: mida.height,
                fit: BoxFit.fill,
              ),
              CustomPaint(size: mida, painter: _Trac(_c, escala)),
            ],
          ),
        ),
      ),
    );
  }
}

/// El que s'ha llegit fins ara.
class _Peu extends StatelessWidget {
  const _Peu({
    required this.roda,
    required this.llegint,
    required this.error,
    required this.onFet,
  });

  final ControladorRoda roda;
  final bool llegint;
  final String? error;
  final VoidCallback? onFet;

  @override
  Widget build(BuildContext context) {
    final d = roda.dades;
    final servei = [?d?.carrega?.index, ?d?.velocitat?.codi].join();
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            if (llegint) const LinearProgressIndicator(),
            if (error case final e?)
              Text(e, style: TextStyle(color: aspecte(Estat.illegal).text)),
            Row(
              children: [
                for (final (nom, valor) in [
                  ('Mida', d?.mida?.toString() ?? ''),
                  ('Càrrega', servei),
                  ('DOT', d?.dot?.codi ?? ''),
                ])
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nom,
                          style: const TextStyle(color: ColorsRodi.secundari),
                        ),
                        Text(
                          valor.isEmpty ? '—' : valor,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            FilledButton(
              onPressed: onFet,
              child: Text(llegint ? 'LLEGINT…' : 'FET'),
            ),
          ],
        ),
      ),
    );
  }
}

/// El rastre del dit i, quan es deixa anar, la línia que es llegeix.
class _Trac extends CustomPainter {
  _Trac(this.c, this.escala) : super(repaint: c);
  final ControladorLinies c;
  final double escala;

  @override
  void paint(Canvas canvas, Size size) {
    final arc = c.arc;
    final punts = arc == null
        ? c.trac
        : [for (var i = 0; i <= 48; i++) arc.punt(i / 48, 0)];
    if (punts.length < 2) return;
    final cami = Path()..moveTo(punts.first.x * escala, punts.first.y * escala);
    for (final p in punts.skip(1)) {
      cami.lineTo(p.x * escala, p.y * escala);
    }
    canvas.drawPath(
      cami,
      Paint()
        ..color = ColorsRodi.groc.withValues(alpha: arc == null ? .55 : .35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Trac old) => old.escala != escala;
}
