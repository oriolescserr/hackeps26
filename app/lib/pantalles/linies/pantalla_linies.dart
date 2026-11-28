import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/tema.dart';
import '../../flanc/desenrotlla.dart';
import '../../flanc/preparador_imatge.dart';
import 'controlador_linies.dart';

const _blau = Color(0xFF00D5FF);

/// Després de la foto del flanc: el recepcionista marca les línies de text (la mida,
/// el DOT) i l'app les redreça per llegir-les. Torna els camins de les franges, una
/// llista buida per llegir només la foto, o null si es cancel·la.
class PantallaLinies extends StatefulWidget {
  const PantallaLinies({
    super.key,
    required this.camiFoto,
    this.eines = const EinesFoto(),
  });

  final String camiFoto;
  final EinesFoto eines;

  @override
  State<PantallaLinies> createState() => _PantallaLiniesState();
}

class _PantallaLiniesState extends State<PantallaLinies> {
  final _c = ControladorLinies();
  FotoBase? _base;
  String? _previa;
  bool _ocupat = false;
  String? _error;
  Timer? _espera;

  @override
  void initState() {
    super.initState();
    _c.addListener(_programaPrevia);
    widget.eines
        .base(widget.camiFoto)
        .then(
          (base) => mounted ? setState(() => _base = base) : null,
          onError: (Object e) => mounted ? setState(() => _error = '$e') : null,
        );
  }

  @override
  void dispose() {
    _espera?.cancel();
    _c.dispose();
    super.dispose();
  }

  // La previsualització es fa quan el dit es para, no a cada moviment del control.
  void _programaPrevia() {
    _espera?.cancel();
    if (_c.arc == null) {
      if (_previa != null) setState(() => _previa = null);
      return;
    }
    _espera = Timer(const Duration(milliseconds: 250), () async {
      final franja = await _franja();
      if (mounted && franja != null) setState(() => _previa = franja);
    });
  }

  Future<String?> _franja() async {
    final (base, arc, migAlt) = (_base, _c.arc, _c.migAlt);
    if (base == null || arc == null || migAlt == null) return null;
    return widget.eines.franja(base, arc, migAlt);
  }

  Future<void> _afegeixLinia() async {
    setState(() => _ocupat = true);
    final franja = _previa ?? await _franja();
    if (franja != null) _c.guardaFranja(franja);
    if (mounted) setState(() => _ocupat = false);
  }

  Future<void> _acaba() async {
    if (_c.arc != null) await _afegeixLinia();
    if (mounted) Navigator.of(context).pop(_c.franges);
  }

  @override
  Widget build(BuildContext context) {
    final base = _base;
    return Scaffold(
      backgroundColor: ColorsRodi.tinta,
      appBar: AppBar(title: const Text('LÍNIES DE TEXT')),
      body: ListenableBuilder(
        listenable: _c,
        builder: (context, _) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Text(
                _c.instruccio,
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
            ),
            Expanded(
              child: switch ((base, _error)) {
                (_, final String error) => Center(
                  child: Text(
                    error,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                (final FotoBase b, _) => LayoutBuilder(
                  builder: (context, espai) => _foto(b, espai.biggest),
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
            _Peu(
              c: _c,
              previa: _previa,
              ocupat: _ocupat,
              onAfegeix: _afegeixLinia,
              onAcaba: _acaba,
              onNomesFoto: () => Navigator.of(context).pop(const <String>[]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _foto(FotoBase base, Size espai) {
    final escala = min(espai.width / base.ample, espai.height / base.alt);
    final mida = Size(base.ample * escala, base.alt * escala);
    return Center(
      child: SizedBox.fromSize(
        size: mida,
        child: GestureDetector(
          onTapUp: (d) => _c.afegeixPunt((
            x: d.localPosition.dx / escala,
            y: d.localPosition.dy / escala,
          )),
          child: Stack(
            children: [
              Image.file(
                File(base.cami),
                width: mida.width,
                height: mida.height,
                fit: BoxFit.fill,
              ),
              CustomPaint(size: mida, painter: _Franja(_c, escala)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Peu extends StatelessWidget {
  const _Peu({
    required this.c,
    required this.previa,
    required this.ocupat,
    required this.onAfegeix,
    required this.onAcaba,
    required this.onNomesFoto,
  });

  final ControladorLinies c;
  final String? previa;
  final bool ocupat;
  final VoidCallback onAfegeix;
  final VoidCallback onAcaba;
  final VoidCallback onNomesFoto;

  @override
  Widget build(BuildContext context) => Container(
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
    child: SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          if (previa case final p?) ...[
            const Text(
              'Així ho llegirà:',
              style: TextStyle(color: ColorsRodi.secundari),
            ),
            Image.file(
              File(p),
              height: 56,
              fit: BoxFit.contain,
              gaplessPlayback: true,
            ),
            Row(
              children: [
                const Text('Alçada'),
                Expanded(
                  child: Slider(
                    value: c.alcada,
                    min: 0.02,
                    max: 0.15,
                    onChanged: c.canviaAlcada,
                  ),
                ),
              ],
            ),
          ],
          Row(
            children: [
              Text(
                c.franges.isEmpty
                    ? 'Cap línia afegida'
                    : '${c.franges.length} ${c.franges.length == 1 ? 'línia afegida' : 'línies afegides'}',
              ),
              const Spacer(),
              TextButton(
                onPressed: c.punts.isEmpty ? null : c.desfes,
                child: const Text('DESFÉS'),
              ),
              TextButton(
                onPressed: c.arc == null || ocupat ? null : onAfegeix,
                child: const Text('AFEGEIX LÍNIA'),
              ),
            ],
          ),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: ocupat ? null : onNomesFoto,
                  child: const Text('NOMÉS LA FOTO'),
                ),
              ),
              Expanded(
                child: FilledButton(
                  onPressed: ocupat || (c.franges.isEmpty && c.arc == null)
                      ? null
                      : onAcaba,
                  child: const Text('LLEGEIX'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Els punts marcats i la franja que es redreçarà.
class _Franja extends CustomPainter {
  _Franja(this.c, this.escala) : super(repaint: c);
  final ControladorLinies c;
  final double escala;

  @override
  void paint(Canvas canvas, Size size) {
    Offset o(Punt p) => Offset(p.x * escala, p.y * escala);
    final arc = c.arc, migAlt = c.migAlt;
    if (arc != null && migAlt != null) {
      final vora = Path();
      const passos = 48;
      for (var i = 0; i <= passos; i++) {
        final p = o(arc.punt(i / passos, migAlt));
        i == 0 ? vora.moveTo(p.dx, p.dy) : vora.lineTo(p.dx, p.dy);
      }
      for (var i = passos; i >= 0; i--) {
        final p = o(arc.punt(i / passos, -migAlt));
        vora.lineTo(p.dx, p.dy);
      }
      vora.close();
      canvas
        ..drawPath(
          vora,
          Paint()..color = ColorsRodi.groc.withValues(alpha: 0.18),
        )
        ..drawPath(
          vora,
          Paint()
            ..color = ColorsRodi.groc
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      // Punt gros a l'inici: la franja es llegeix des d'aquí.
      canvas.drawCircle(o(arc.punt(0, 0)), 7, Paint()..color = ColorsRodi.groc);
    }
    for (final p in c.punts) {
      canvas.drawCircle(o(p), 6, Paint()..color = _blau);
    }
  }

  @override
  bool shouldRepaint(_Franja old) => old.escala != escala;
}
