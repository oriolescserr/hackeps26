import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart' hide Text;

import '../../contracte/model.dart';
import '../../core/tema.dart';
import '../../dades/arxiu_fotos.dart';
import '../../flanc/desenrotlla.dart';
import '../../flanc/preparador_imatge.dart';
import '../../widgets/barra_rodi.dart';
import '../../widgets/easter_egg.dart'; // Easter egg
import '../roda/controlador_roda.dart';
import 'controlador_linies.dart';

/// Després de la foto del flanc: el recepcionista passa el dit per sobre del text (la
/// mida, el DOT) i, en deixar-lo anar, l'app el redreça i el llegeix. Amb ACCEPTAR
/// torna el que ha llegit a cada línia (encara que no hi hagi trobat res); null si se
/// surt enrere.
class PantallaLinies extends StatefulWidget {
  const PantallaLinies({
    super.key,
    required this.camiFoto,
    required this.roda,
    this.eines = const EinesFoto(),
    this.onInici,
  });

  final String camiFoto;
  final ControladorRoda roda;
  final EinesFoto eines;

  /// El logotip de la capçalera.
  final VoidCallback? onInici;

  @override
  State<PantallaLinies> createState() => _PantallaLiniesState();
}

class _PantallaLiniesState extends State<PantallaLinies> {
  final _c = ControladorLinies();
  FotoBase? _base;
  final _linies = <List<String>>[];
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
    final costat = max(base.ample, base.alt);
    final arc = _c.acaba(costat);
    if (arc == null) return;
    setState(() {
      _llegint = true;
      _error = null;
    });
    try {
      final franges = await widget.eines.franges(base, arc, _c.gruix * costat);
      final marca = DateTime.now().millisecondsSinceEpoch;
      unawaited(
        arxivaFoto(
          franges.first,
          '${widget.roda.posicio.codi}_${marca}_linia.jpg',
        ),
      );
      _linies.add(await widget.roda.llegeixLinia(franges));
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
      backgroundColor: Colors.white,
      appBar: BarraRodi(onInici: widget.onInici),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Flanc - ${widget.roda.posicio.nom}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Passeu el dit per sobre del text: la mida i després el DOT.',
                style: TextStyle(fontFamily: fontSistema, fontSize: 14),
              ),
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
          _Peu(
            c: _c,
            llegint: _llegint,
            error: _error,
            onAccepta: _llegint
                ? null
                : () => Navigator.of(context).pop(_linies),
          ),
        ],
      ),
    ),
  );

  Widget _foto(FotoBase base, Size espai) {
    // Sempre a tot l'ample: si és més alta que l'espai, se'n retalla el mateix
    // de dalt i de baix.
    final escala = espai.width / base.ample;
    final mida = Size(base.ample * escala, base.alt * escala);
    Punt punt(Offset o) => (x: o.dx / escala, y: o.dy / escala);
    return ClipRect(
      child: OverflowBox(
        minWidth: mida.width,
        maxWidth: mida.width,
        minHeight: mida.height,
        maxHeight: mida.height,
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
              CustomPaint(
                size: mida,
                painter: _Trac(_c, escala, max(base.ample, base.alt) * escala),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// El gruix i el botó d'acceptar.
class _Peu extends StatelessWidget {
  const _Peu({
    required this.c,
    required this.llegint,
    required this.error,
    required this.onAccepta,
  });

  final ControladorLinies c;
  final bool llegint;
  final String? error;
  final VoidCallback? onAccepta;

  @override
  Widget build(BuildContext context) {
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
            Row(
              children: [
                const Text('Gruix', style: estilSistema),
                const SizedBox(width: 12),
                const Icon(Icons.circle, size: 8),
                Expanded(
                  child: ListenableBuilder(
                    listenable: c,
                    builder: (context, _) => Slider(
                      value: c.gruix,
                      min: ControladorLinies.gruixMinim,
                      max: ControladorLinies.gruixMaxim,
                      onChanged: llegint ? null : c.canviaGruix,
                      onChangeEnd: (_) => c.acabaGruix(),
                    ),
                  ),
                ),
                const Icon(Icons.circle, size: 20),
              ],
            ),
            if (error case final e?)
              Text(
                e,
                style: TextStyle(
                  fontFamily: fontSistema,
                  color: aspecte(Estat.illegal).text,
                ),
              ),
            FilledButton(
              onPressed: onAccepta,
              child: Text(llegint ? 'CARREGANT…' : 'ACCEPTAR'),
            ),
          ],
        ),
      ),
    );
  }
}

/// El rastre del dit i, quan es deixa anar, la línia que es llegeix.
class _Trac extends CustomPainter {
  _Trac(this.c, this.escala, this.costat) : super(repaint: c);
  final ControladorLinies c;
  final double escala;

  /// Costat llarg de la foto a la pantalla.
  final double costat;

  @override
  void paint(Canvas canvas, Size size) {
    if (c.ajustant) {
      canvas.drawCircle(
        size.center(Offset.zero),
        c.gruix * costat / 2,
        Paint()..color = ColorsRodi.groc.withValues(alpha: .55),
      );
    }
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
        ..strokeWidth = c.gruix * costat
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Trac old) => old.escala != escala || old.costat != costat;
}
