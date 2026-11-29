import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Text;

import '../../core/format.dart';
import '../../core/tema.dart';
import '../../profunditat/detecta_cercle.dart';
import '../../profunditat/detecta_goma.dart';
import '../../profunditat/detecta_moneda.dart';
import '../../profunditat/ellipse.dart';
import '../../profunditat/moneda.dart';
import '../../widgets/barra_rodi.dart';
import '../../widgets/easter_egg.dart'; // Easter egg
import 'controlador_moneda.dart';

const _blau = Color(0xFF00D5FF);

/// A quina distància del punt (en píxels de pantalla) s'agafa amb el dit.
const _radiAgafar = 26.0;

/// Un punt que s'està arrossegant: de la línia de la goma o de la vora de la moneda.
typedef _PuntActiu = ({bool goma, int index});

/// Mesura la fondària d'una ranura: la moneda i la línia de la goma es troben soles
/// si es veuen clares; si no, es marquen a mà sobre la foto.
/// Torna els mm amb `Navigator.pop`, o null si es cancel·la.
class PantallaMoneda extends StatefulWidget {
  const PantallaMoneda({
    super.key,
    required this.camiFoto,
    required this.zona,
    this.onInici,
  });

  final String camiFoto;
  final String zona;

  /// El logotip de la capçalera.
  final VoidCallback? onInici;

  @override
  State<PantallaMoneda> createState() => _PantallaMonedaState();
}

class _PantallaMonedaState extends State<PantallaMoneda> {
  final _c = ControladorMoneda();
  ui.Image? _imatge;
  String? _error;

  /// On és el dit mentre es prem, en coordenades de pantalla de la foto. Si
  /// s'arrossega un punt, és on és el punt (el dit pot ser una mica més enllà).
  Offset? _dit;

  /// El punt que s'està arrossegant, si el dit ha començat a sobre d'un.
  _PuntActiu? _actiu;

  /// Del dit al punt en agafar-lo, perquè no salti cap al dit.
  Offset _desfasament = Offset.zero;

  @override
  void initState() {
    super.initState();
    _carrega();
  }

  @override
  void dispose() {
    _c.dispose();
    _imatge?.dispose();
    super.dispose();
  }

  // Es descodifica a mà perquè la mida i els punts facin servir els mateixos píxels.
  Future<void> _carrega() async {
    try {
      final bytes = await File(widget.camiFoto).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      if (!mounted) return;
      setState(() => _imatge = frame.image);
      await _buscaMoneda(frame.image);
    } on Exception catch (e) {
      if (mounted) setState(() => _error = "No s'ha pogut obrir la foto: $e");
    }
  }

  /// Si no la troba, la vora es marca a mà com sempre.
  Future<void> _buscaMoneda(ui.Image imatge) async {
    _c.comencaCerca();
    final dades = await imatge.toByteData();
    if (dades == null || !mounted) return;
    final (clara, vora, goma) = await _enUnAltreFil(
      dades.buffer.asUint8List(),
      imatge.width,
      imatge.height,
    );
    if (!mounted) return;
    if (clara != null) {
      _c.proposaPunts(clara);
    } else {
      _c.proposa(vora, goma);
    }
  }

  void _fesServir() {
    final mm = _c.mesura?.profunditatMm;
    if (mm != null) Navigator.of(context).pop(max(0.0, mm));
  }

  @override
  Widget build(BuildContext context) {
    final imatge = _imatge;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: BarraRodi(onInici: widget.onInici),
      body: ListenableBuilder(
        listenable: _c,
        builder: (context, _) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Moneda - ${widget.zona}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            _Capcalera(_c),
            Expanded(
              child: imatge == null
                  ? Center(
                      child: _error == null
                          ? const CircularProgressIndicator()
                          : Text(_error!, style: estilSistema),
                    )
                  : LayoutBuilder(
                      builder: (context, mida) => _foto(imatge, mida.biggest),
                    ),
            ),
            _Peu(c: _c, onFesServir: _fesServir),
          ],
        ),
      ),
    );
  }

  /// El punt (de la vora o de la goma) més a prop de [p], si n'hi ha prou a prop.
  _PuntActiu? _puntSota(Offset p, double escala) {
    _PuntActiu? millor;
    var distancia = _radiAgafar;
    for (final (i, q) in _c.nansVora.indexed) {
      final d = (q * escala - p).distance;
      if (d <= distancia) {
        distancia = d;
        millor = (goma: false, index: i);
      }
    }
    for (final (i, q) in _c.goma.indexed) {
      final d = (q * escala - p).distance;
      if (d <= distancia) {
        distancia = d;
        millor = (goma: true, index: i);
      }
    }
    return millor;
  }

  Offset _posicio(_PuntActiu a) =>
      a.goma ? _c.goma[a.index] : _c.nansVora[a.index];

  Widget _foto(ui.Image imatge, Size espai) {
    // Sempre a tot l'ample: si és més alta que l'espai, se'n retalla el mateix
    // de dalt i de baix.
    final escala = espai.width / imatge.width;
    final mida = Size(imatge.width * escala, imatge.height * escala);
    final retall = max(0.0, (mida.height - espai.height) / 2);
    Offset dins(Offset p) => Offset(
      p.dx.clamp(0, mida.width),
      p.dy.clamp(retall, mida.height - retall),
    );
    final dit = _dit;
    // La lupa va per sobre del dit (o per sota si el dit és a dalt de tot).
    final desplacament = dit != null && dit.dy - retall < 170 ? 110.0 : -110.0;
    return ClipRect(
      child: OverflowBox(
        minWidth: mida.width,
        maxWidth: mida.width,
        minHeight: mida.height,
        maxHeight: mida.height,
        child: Listener(
          onPointerDown: (e) {
            final p = dins(e.localPosition);
            final agafat = _puntSota(p, escala);
            if (agafat == null) {
              setState(() => _dit = p);
              return;
            }
            final lloc = _posicio(agafat) * escala;
            setState(() {
              _actiu = agafat;
              _desfasament = lloc - p;
              _dit = lloc;
            });
          },
          onPointerMove: (e) {
            final p = dins(e.localPosition);
            if (_actiu case final a?) {
              final lloc = dins(p + _desfasament);
              if (a.goma) {
                _c.movaGoma(a.index, lloc / escala);
              } else {
                _c.movaVora(a.index, lloc / escala);
              }
              setState(() => _dit = lloc);
            } else {
              setState(() => _dit = p);
            }
          },
          onPointerUp: (_) {
            final punt = _dit;
            final arrossegat = _actiu != null;
            _c.acabaArrossegament();
            setState(() {
              _dit = null;
              _actiu = null;
            });
            // En deixar anar un punt arrossegat no se'n posa cap de nou.
            if (punt != null && !arrossegat) _c.afegeix(punt / escala);
          },
          onPointerCancel: (_) {
            _c.acabaArrossegament();
            setState(() {
              _dit = null;
              _actiu = null;
            });
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              RawImage(
                image: imatge,
                width: mida.width,
                height: mida.height,
                fit: BoxFit.fill,
              ),
              CustomPaint(size: mida, painter: _Marques(_c, escala, _actiu)),
              if (dit != null)
                Positioned(
                  left: dit.dx - 60,
                  top: dit.dy + desplacament - 60,
                  child: RawMagnifier(
                    size: const Size(120, 120),
                    magnificationScale: 3,
                    focalPointOffset: Offset(0, -desplacament),
                    decoration: const MagnifierDecoration(
                      shape: CircleBorder(
                        side: BorderSide(color: ColorsRodi.groc, width: 3),
                      ),
                    ),
                    child: const _Creu(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Primer la moneda clara sobre goma negra (la rodona i la ratlla de la goma); si
/// no, l'anell daurat i la seva goma.
// Fora de la classe perquè el fil nou no s'endugui la pantalla.
Future<(PropostaMoneda?, Ellipse?, (Offset, Offset)?)> _enUnAltreFil(
  Uint8List rgba,
  int ample,
  int alt,
) => Isolate.run(() {
  final clara = detectaMonedaClara(rgba, ample, alt);
  if (clara != null) return (clara, null, null);
  final vora = detectaMoneda(rgba, ample, alt);
  if (vora == null) return (null, null, null);
  return (null, vora, detectaGoma(rgba, ample, alt, vora));
});

class _Capcalera extends StatelessWidget {
  const _Capcalera(this.c);
  final ControladorMoneda c;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
    child: Row(
      spacing: 12,
      children: [
        Expanded(
          child: Text(
            c.instruccio,
            style: const TextStyle(fontFamily: fontSistema, fontSize: 14),
          ),
        ),
        SegmentedButton<Moneda>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            foregroundColor: ColorsRodi.tinta,
            selectedForegroundColor: ColorsRodi.tinta,
            selectedBackgroundColor: ColorsRodi.groc,
          ),
          segments: [
            for (final m in Moneda.values)
              ButtonSegment(value: m, label: Text(m.nom)),
          ],
          selected: {c.moneda},
          onSelectionChanged: (s) => c.canviaMoneda(s.single),
        ),
      ],
    ),
  );
}

class _Peu extends StatelessWidget {
  const _Peu({required this.c, required this.onFesServir});
  final ControladorMoneda c;
  final VoidCallback onFesServir;

  @override
  Widget build(BuildContext context) {
    final mesura = c.mesura;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              children: [
                Text(
                  mesura == null
                      ? '– mm'
                      : '${formataMm(max(0, mesura.profunditatMm))} mm',
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: c.buit ? null : c.desfes,
                  child: const Text('DESFÉS'),
                ),
                TextButton(
                  onPressed: c.buit ? null : c.reinicia,
                  child: const Text('DE NOU'),
                ),
              ],
            ),
            if (mesura != null)
              Text(
                'Escala: ${formataMm(1 / mesura.mmPerPx)} píxels per mm · '
                'desajust del cercle: ${mesura.errorAjustMm.toStringAsFixed(2).replaceAll('.', ',')} mm',
                style: const TextStyle(
                  fontFamily: fontSistema,
                  fontSize: 13,
                  color: ColorsRodi.secundari,
                ),
              ),
            for (final avis in c.avisos)
              Text(
                avis,
                style: const TextStyle(
                  fontFamily: fontSistema,
                  color: Color(0xFFB3231B),
                  fontWeight: FontWeight.w700,
                ),
              ),
            if (c.fase == FaseMoneda.vora)
              FilledButton(
                onPressed: c.potPassarAGoma ? c.passaAGoma : null,
                child: const Text('ARA LA GOMA'),
              )
            else
              FilledButton(
                onPressed: c.valida ? onFesServir : null,
                child: Text(
                  mesura == null
                      ? 'MARQUEU LA GOMA'
                      : 'FER SERVIR ${formataMm(max(0, mesura.profunditatMm))} MM',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Punts de la vora (grocs), cercle reconstruït i línia de la goma (blava). Els
/// punts es poden arrossegar: duen una vora blanca, i el que s'agafa és més petit,
/// perquè la lupa l'amplia i taparia la ranura.
class _Marques extends CustomPainter {
  _Marques(this.c, this.escala, this.actiu) : super(repaint: c);
  final ControladorMoneda c;
  final double escala;
  final _PuntActiu? actiu;

  @override
  void paint(Canvas canvas, Size size) {
    final linia = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final cercle = c.cercle;
    if (cercle != null) {
      canvas.drawCircle(
        cercle.centre * escala,
        cercle.radi * escala,
        linia..color = ColorsRodi.groc,
      );
    }
    if (c.ellipse case final e?) {
      final vora = Path()
        ..addPolygon([
          for (var i = 0; i < 96; i++) e.punt(i * pi / 48) * escala,
        ], true);
      canvas.drawPath(vora, linia..color = ColorsRodi.groc);
    }
    final goma = c.goma;
    if (goma.length == 2) {
      final a = goma[0] * escala, b = goma[1] * escala;
      final d = b - a;
      canvas.drawLine(a - d, b + d, linia..color = _blau);
    }
    // Si la moneda s'ha trobat sola, se'n veu només una mostra de punts.
    for (final (i, p) in c.nansVora.indexed) {
      _punt(
        canvas,
        p * escala,
        ColorsRodi.groc,
        actiu == (goma: false, index: i),
      );
    }
    for (final (i, p) in goma.indexed) {
      _punt(canvas, p * escala, _blau, actiu == (goma: true, index: i));
    }
  }

  void _punt(Canvas canvas, Offset lloc, Color color, bool agafat) {
    final radi = agafat ? 4.0 : 7.0;
    canvas
      ..drawCircle(lloc, radi, Paint()..color = color)
      ..drawCircle(
        lloc,
        radi,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = agafat ? 1 : 2
          ..color = Colors.white,
      );
  }

  @override
  bool shouldRepaint(_Marques old) =>
      old.escala != escala || old.actiu != actiu;
}

class _Creu extends StatelessWidget {
  const _Creu();

  @override
  Widget build(BuildContext context) => const Center(
    child: SizedBox(
      width: 24,
      height: 24,
      child: CustomPaint(painter: _PintaCreu()),
    ),
  );
}

class _PintaCreu extends CustomPainter {
  const _PintaCreu();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = _blau
      ..strokeWidth = 1.5;
    final c = size.center(Offset.zero);
    canvas.drawLine(Offset(c.dx, 0), Offset(c.dx, size.height), p);
    canvas.drawLine(Offset(0, c.dy), Offset(size.width, c.dy), p);
  }

  @override
  bool shouldRepaint(_PintaCreu old) => false;
}
