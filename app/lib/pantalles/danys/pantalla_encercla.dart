import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Text;

import '../../contracte/model.dart' show Estat;
import '../../core/tema.dart';
import '../../danys/imatge.dart';
import '../../danys/regles.dart' show Caixa;
import '../../widgets/barra_rodi.dart';
import '../../widgets/easter_egg.dart'; // Easter egg

/// La foto que torna la pantalla i on s'ha encerclat, en píxels de la foto
/// reduïda. Sense `zona` és la foto tal com era.
typedef FotoEncerclada = ({String cami, Rect? zona});

/// El costat llarg amb què es treballa, el mateix que els fotogrames de la volta.
const _costatMaxim = 1280;

/// Després de la foto d'un desperfecte: es rodeja amb el dit i queda marcat com
/// els que troba la volta de 360°. Tornar a dibuixar substitueix l'anella.
class PantallaEncercla extends StatefulWidget {
  const PantallaEncercla({super.key, required this.camiFoto, this.inicial});

  final String camiFoto;

  /// L'anella d'abans, quan es torna a obrir.
  final Rect? inicial;

  @override
  State<PantallaEncercla> createState() => _PantallaEncerclaState();
}

class _PantallaEncerclaState extends State<PantallaEncercla> {
  ui.Image? _imatge;
  late Rect? _zona = widget.inicial;

  /// El traç del dit, en píxels de la foto, mentre es dibuixa.
  final _trac = <Offset>[];
  bool _desant = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _carrega();
  }

  @override
  void dispose() {
    _imatge?.dispose();
    super.dispose();
  }

  Future<void> _carrega() async {
    try {
      final bytes = await File(widget.camiFoto).readAsBytes();
      final codec = await ui.instantiateImageCodecWithSize(
        await ui.ImmutableBuffer.fromUint8List(bytes),
        getTargetSize: (ample, alt) {
          final k = min(1.0, _costatMaxim / max(ample, alt));
          return ui.TargetImageSize(
            width: (ample * k).round(),
            height: (alt * k).round(),
          );
        },
      );
      final imatge = (await codec.getNextFrame()).image;
      if (!mounted) return imatge.dispose();
      setState(() => _imatge = imatge);
    } on Exception catch (e) {
      debugPrint('Error obrint la foto: $e');
      if (mounted) setState(() => _error = "No s'ha pogut obrir la foto.");
    }
  }

  /// En aixecar el dit: l'anella que envolta el traç. Un toc no esborra res.
  void _acaba(ui.Image imatge) {
    if (_trac.isEmpty) return;
    var caixa = Rect.fromPoints(_trac.first, _trac.first);
    for (final p in _trac) {
      caixa = caixa.expandToInclude(Rect.fromPoints(p, p));
    }
    final minim = imatge.width / 20;
    setState(() {
      _trac.clear();
      if (caixa.longestSide < minim) return;
      _zona = Rect.fromCenter(
        center: caixa.center,
        width: max(minim, caixa.width),
        height: max(minim, caixa.height),
      );
    });
  }

  Future<void> _accepta(ui.Image imatge, Rect zona) async {
    setState(() {
      _desant = true;
      _error = null;
    });
    try {
      final dades = (await imatge.toByteData())!;
      final jpeg = await _marca(
        Fotograma(imatge.width, imatge.height, dades.buffer.asUint8List()),
        Caixa(zona.left, zona.top, zona.width, zona.height),
      );
      final dir = await Directory.systemTemp.createTemp('encercla');
      final fitxer = File('${dir.path}/dany.jpg');
      await fitxer.writeAsBytes(jpeg);
      if (mounted) {
        Navigator.of(context)
            .pop<FotoEncerclada>((cami: fitxer.path, zona: zona));
      }
    } on Exception catch (e) {
      debugPrint('Error marcant la foto: $e');
      if (mounted) {
        setState(() {
          _desant = false;
          _error = "No s'ha pogut marcar la foto. Torneu-ho a provar.";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final imatge = _imatge;
    final zona = _zona;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const BarraRodi(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              'Desperfecte',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Text(
              zona == null
                  ? 'Encercleu-lo amb el dit.'
                  : 'Per refer-ho, torneu a encerclar.',
              style: const TextStyle(fontFamily: fontSistema, fontSize: 14),
            ),
          ),
          Expanded(
            child: imatge != null
                ? LayoutBuilder(
                    builder: (context, espai) => _foto(imatge, espai.biggest),
                  )
                : Center(
                    child: _error == null
                        ? const CircularProgressIndicator()
                        : null,
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error case final error?)
                    Text(
                      error,
                      style: TextStyle(
                        fontFamily: fontSistema,
                        color: aspecte(Estat.illegal).text,
                      ),
                    ),
                  FilledButton(
                    onPressed: imatge == null || zona == null || _desant
                        ? null
                        : () => _accepta(imatge, zona),
                    child: Text(_desant ? 'UN MOMENT…' : 'ACCEPTAR'),
                  ),
                  TextButton(
                    onPressed: _desant
                        ? null
                        : () => Navigator.of(context).pop<FotoEncerclada>((
                            cami: widget.camiFoto,
                            zona: null,
                          )),
                    child: const Text('SENSE ENCERCLAR'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _foto(ui.Image imatge, Size espai) {
    final escala = min(
      espai.width / imatge.width,
      espai.height / imatge.height,
    );
    final mida = Size(imatge.width * escala, imatge.height * escala);
    Offset punt(Offset o) =>
        Offset(o.dx.clamp(0, mida.width), o.dy.clamp(0, mida.height)) / escala;
    return Center(
      child: GestureDetector(
        // Tot el traç compta, des d'on s'ha posat el dit.
        onPanDown: _desant
            ? null
            : (d) => setState(() {
                _trac
                  ..clear()
                  ..add(punt(d.localPosition));
              }),
        onPanUpdate: _desant
            ? null
            : (d) => setState(() => _trac.add(punt(d.localPosition))),
        onPanEnd: _desant ? null : (_) => _acaba(imatge),
        onPanCancel: () => setState(_trac.clear),
        child: CustomPaint(
          key: const ValueKey('foto'),
          foregroundPainter: _Anella(_zona, List.of(_trac), escala),
          child: RawImage(
            image: imatge,
            width: mida.width,
            height: mida.height,
            fit: BoxFit.fill,
          ),
        ),
      ),
    );
  }
}

// Fora de la classe perquè el fil nou no s'endugui la pantalla.
Future<List<int>> _marca(Fotograma foto, Caixa zona) =>
    Isolate.run(() => fotoEncerclada(foto, zona));

/// El traç del dit mentre es dibuixa; si no, l'anella tal com quedarà a la foto.
class _Anella extends CustomPainter {
  const _Anella(this.zona, this.trac, this.escala);

  final Rect? zona;
  final List<Offset> trac;
  final double escala;

  @override
  void paint(Canvas canvas, Size size) {
    final gruix = gruixAnella(size.width);
    Paint ratlla(Color color, double ample) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = ample;
    final Path cami;
    if (trac.length > 1) {
      cami = Path()..addPolygon([for (final p in trac) p * escala], false);
    } else if (zona case final z?) {
      cami = Path()
        ..addOval(Rect.fromPoints(z.topLeft * escala, z.bottomRight * escala));
    } else {
      return;
    }
    canvas
      ..drawPath(cami, ratlla(ColorsRodi.tinta, gruix + 3))
      ..drawPath(cami, ratlla(ColorsRodi.groc, gruix));
  }

  @override
  bool shouldRepaint(_Anella old) =>
      old.zona != zona || old.trac.length != trac.length;
}
