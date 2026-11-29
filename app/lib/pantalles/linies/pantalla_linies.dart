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
import '../../widgets/roda_rodant.dart';
import '../roda/controlador_roda.dart';
import '../roda/lectura_flanc.dart';
import 'controlador_linies.dart';

/// Després de la foto del flanc: el recepcionista passa el dit per sobre del text (la
/// mida, el DOT) i l'app el redreça i el llegeix en segon pla, alhora que la foto
/// sencera. Es pot continuar marcant o acceptar sense esperar. Torna true amb
/// ACCEPTAR; null si se surt enrere.
class PantallaLinies extends StatefulWidget {
  const PantallaLinies({
    super.key,
    required this.lectura,
    required this.roda,
    this.eines = const EinesFoto(),
    this.onInici,
  });

  final LecturaFlanc lectura;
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

  /// Les línies es redrecen d'una en una: cada una descodifica la foto sencera.
  Future<void> _cua = Future.value();
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.eines
        .base(widget.lectura.cami)
        .then(
          (base) {
            if (!mounted) return;
            setState(() => _base = base);
            // Després de la base, perquè la foto es pugui marcar com més aviat millor.
            unawaited(widget.roda.llegeixFoto(widget.lectura));
          },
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

  void _acaba(FotoBase base) {
    final costat = max(base.ample, base.alt);
    final arc = _c.acaba(costat);
    if (arc == null) return;
    final gruix = _c.gruix * costat;
    final franges = _cua.then((_) => widget.eines.franges(base, arc, gruix));
    _cua = franges.then((f) {
      final marca = DateTime.now().millisecondsSinceEpoch;
      unawaited(
        arxivaFoto(f.first, '${widget.roda.posicio.codi}_${marca}_linia.jpg'),
      );
    }, onError: (Object _) {}); // l'error el rep la lectura
    unawaited(widget.roda.llegeixLinia(widget.lectura, franges));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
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
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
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
            // La foto es veu de seguida, al mateix lloc on es podrà marcar.
            null when _error == null => Stack(
              fit: StackFit.expand,
              children: [
                Image.file(
                  File(widget.lectura.cami),
                  fit: BoxFit.fitWidth,
                  cacheWidth: 1200,
                ),
                const Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: ColorsRodi.tinta,
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: RodaGirant(color: ColorsRodi.groc, size: 44),
                    ),
                  ),
                ),
              ],
            ),
            null => const SizedBox.shrink(),
          },
        ),
        ListenableBuilder(
          listenable: widget.roda,
          builder: (context, _) => _Peu(
            c: _c,
            lectura: widget.lectura,
            error: _error ?? widget.lectura.error,
            onAccepta: () => Navigator.of(context).pop(true),
          ),
        ),
      ],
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
          onPanDown: (d) => _c.comenca(punt(d.localPosition)),
          onPanUpdate: (d) => _c.mou(punt(d.localPosition)),
          onPanEnd: (_) => _acaba(base),
          child: Stack(
            children: [
              Image.file(
                File(base.cami),
                width: mida.width,
                height: mida.height,
                fit: BoxFit.fill,
              ),
              _TracAnimat(
                c: _c,
                roda: widget.roda,
                lectura: widget.lectura,
                mida: mida,
                escala: escala,
                costat: max(base.ample, base.alt) * escala,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// El que s'ha trobat, el gruix i el botó d'acceptar, que no espera la lectura.
class _Peu extends StatelessWidget {
  const _Peu({
    required this.c,
    required this.lectura,
    required this.error,
    required this.onAccepta,
  });

  final ControladorLinies c;
  final LecturaFlanc lectura;
  final String? error;
  final VoidCallback onAccepta;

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
            _Trobat(lectura),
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
                      onChanged: c.canviaGruix,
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
            FilledButton(onPressed: onAccepta, child: const Text('ACCEPTAR')),
          ],
        ),
      ),
    );
  }
}

/// El que s'ha trobat fins ara: cada dada surt així que es llegeix.
class _Trobat extends StatelessWidget {
  const _Trobat(this.lectura);
  final LecturaFlanc lectura;

  @override
  Widget build(BuildContext context) {
    final d = lectura.dades;
    final index = '${d.carrega?.index ?? ''}${d.velocitat?.codi ?? ''}';
    return Semantics(
      liveRegion: true,
      child: Row(
        spacing: 8,
        children: [
          Expanded(flex: 5, child: _dada('MIDA', d.mida?.toString())),
          Expanded(
            flex: 3,
            child: _dada('ÍNDEX', index.isEmpty ? null : index),
          ),
          Expanded(flex: 3, child: _dada('DOT', d.dot?.codi)),
        ],
      ),
    );
  }

  Widget _dada(String nom, String? valor) {
    final verd = aspecte(Estat.correcte);
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: valor == null ? ColorsRodi.fons : verd.fons,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: 4,
            children: [
              Text(
                nom,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .6,
                  color: ColorsRodi.secundari,
                ),
              ),
              if (valor != null)
                Icon(Icons.check_circle, size: 14, color: verd.text)
              // Només mentre es llegeix una línia marcada: és el que s'ha demanat.
              else if (lectura.liniesPendents > 0)
                const RodaGirant(color: ColorsRodi.tinta, size: 14),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              valor ?? '—',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// El traç i, mentre es llegeix una línia, la petjada que s'hi va marcant.
class _TracAnimat extends StatefulWidget {
  const _TracAnimat({
    required this.c,
    required this.roda,
    required this.lectura,
    required this.mida,
    required this.escala,
    required this.costat,
  });

  final ControladorLinies c;
  final ControladorRoda roda;
  final LecturaFlanc lectura;
  final Size mida;
  final double escala;
  final double costat;

  @override
  State<_TracAnimat> createState() => _TracAnimatState();
}

class _TracAnimatState extends State<_TracAnimat>
    with TickerProviderStateMixin {
  late final _avanc = AnimationController(vsync: this);

  /// La petjada sencera apareix a poc a poc.
  late final _entrada = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  var _linies = 0;

  @override
  void initState() {
    super.initState();
    widget.roda.addListener(_segueix);
  }

  void _segueix() {
    final lectura = widget.lectura;
    final quieta = MediaQuery.disableAnimationsOf(context);
    if (lectura.linies.length != _linies) {
      _linies = lectura.linies.length;
      _avanc.value = 0;
      _entrada.value = 0;
      quieta ? _entrada.value = 1 : _entrada.forward();
    }
    if (quieta) {
      _avanc.value = lectura.avancLinia;
    } else if (_avanc.value < lectura.avancLinia) {
      // Amb la durada posada: si no, un pas curt duraria només un instant.
      _avanc.animateTo(
        lectura.avancLinia,
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOut,
      );
    }
    setState(() {}); // la petjada surt i marxa amb la lectura
  }

  @override
  void dispose() {
    widget.roda.removeListener(_segueix);
    _avanc.dispose();
    _entrada.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: widget.mida,
      painter: _Trac(
        widget.c,
        _avanc,
        _entrada,
        widget.escala,
        widget.costat,
        llegint: widget.lectura.liniesPendents > 0,
      ),
    ),
  );
}

/// El rastre del dit i, quan es deixa anar, la línia que es llegeix.
class _Trac extends CustomPainter {
  _Trac(
    this.c,
    this.avanc,
    this.entrada,
    this.escala,
    this.costat, {
    required this.llegint,
  }) : super(repaint: Listenable.merge([c, avanc, entrada]));
  final ControladorLinies c;

  /// Quant s'ha llegit de la línia.
  final Animation<double> avanc;

  /// De 0 a 1, com de visible és la petjada.
  final Animation<double> entrada;
  final bool llegint;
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
    if (arc != null && llegint) _petjada(canvas, arc);
  }

  /// La mateixa petjada que [RodaRodant], sobre la línia: es marca el que s'ha llegit.
  void _petjada(Canvas canvas, Arc arc) {
    final alt = min(c.gruix * costat * .6, 22.0);
    final pas = alt * 13 / 22;
    final llarg = arc.longitud * escala;
    Offset lloc(double x) {
      final p = arc.punt(x / llarg, 0);
      return Offset(p.x * escala, p.y * escala);
    }

    // Cada fletxa s'encén a mesura que el front, llarg i suau, li passa per sobre.
    final front = pas * 5;
    final fins = avanc.value * (llarg + front);
    final visible = Curves.easeOut.transform(entrada.value);
    final tac = tacPetjada(alt, pas);
    for (var x = 0.0; x + pas <= llarg; x += pas) {
      final fet = Curves.easeInOut.transform(
        ((fins - x) / front).clamp(0.0, 1.0),
      );
      final ple = Paint()
        ..color = ColorsRodi.groc.withValues(
          alpha: visible * (.18 + .52 * fet),
        );
      final p = lloc(x);
      canvas
        ..save()
        ..translate(p.dx, p.dy)
        ..rotate((lloc(x + pas) - p).direction)
        ..drawPath(tac, ple)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Trac old) =>
      old.escala != escala || old.costat != costat || old.llegint != llegint;
}
