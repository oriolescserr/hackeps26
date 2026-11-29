import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../app.dart';
import '../../contracte/model.dart';
import '../../contracte/taules.dart';
import '../../core/progres.dart';
import '../../core/tema.dart';
import '../../dades/arxiu_fotos.dart';
import '../../dades/fotos_locals.dart';
import '../../flanc/regles.dart' show midaValida;
import '../../widgets/barra_rodi.dart';
import '../../widgets/easter_egg.dart'; // Easter egg
import '../../widgets/foto_ampliable.dart';
import '../../widgets/peu_accio.dart';
import '../../widgets/rail_progres.dart';
import '../../widgets/roda_rodant.dart';
import '../../widgets/titol_pantalla.dart';
import '../linies/pantalla_linies.dart';
import '../moneda/pantalla_moneda.dart';
import 'controlador_roda.dart';
import 'foto_flanc.dart';

part 'pas_flanc.dart';

/// Una roda en dues pantalles: primer el flanc, després la profunditat.
class PantallaRoda extends StatefulWidget {
  const PantallaRoda({
    super.key,
    required this.serveis,
    required this.vehicle,
    required this.posicio,
    this.pasInicial = 0,
  });

  final Serveis serveis;

  /// Tal com era en obrir la roda.
  final Vehicle vehicle;
  final Posicio posicio;

  /// 0 obre el flanc; 1, la profunditat.
  final int pasInicial;

  @override
  State<PantallaRoda> createState() => _PantallaRodaState();
}

class _PantallaRodaState extends State<PantallaRoda> {
  late final ControladorRoda _c = ControladorRoda(
    lector: widget.serveis.lector,
    preparador: widget.serveis.preparador,
    taller: widget.serveis.taller,
    vehicleId: widget.vehicle.id,
    posicio: widget.posicio,
    inicial: widget.vehicle.pneumatics[widget.posicio],
  );
  late final _camps = {
    for (final camp in CampFlanc.values)
      camp: TextEditingController(text: _c.camp(camp)),
  };
  late final _profunditats = {
    for (final zona in Zona.values)
      zona: TextEditingController(
        text: switch (_c.profunditat.de(zona)) {
          final mm? => mm.toString().replaceAll('.', ','),
          null => '',
        },
      ),
  };

  /// Com era la roda en obrir-la, per saber si cal desar-la en saltar de pas.
  late final String _inicial;

  @override
  void initState() {
    super.initState();
    _inicial = jsonEncode(_c.pneumatic.toJson());
    _c.addListener(_omple);
  }

  /// 0 és el flanc; 1, la profunditat.
  late var _pas = widget.pasInicial;

  @override
  void dispose() {
    _c.dispose();
    for (final camp in _camps.values) {
      camp.dispose();
    }
    for (final camp in _profunditats.values) {
      camp.dispose();
    }
    super.dispose();
  }

  /// Foto → passar el dit per sobre del text. Tota la lectura va en segon pla.
  Future<void> _foto(ImageSource font) async {
    final foto = await ImagePicker().pickImage(source: font, imageQuality: 95);
    if (foto == null || !mounted) return;
    unawaited(
      arxivaFoto(
        foto.path,
        '${widget.posicio.codi}_${DateTime.now().millisecondsSinceEpoch}.jpg',
      ),
    );
    final lectura = _c.novaFoto(foto.path);
    final acceptada = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PantallaLinies(
          lectura: lectura,
          roda: _c,
          onInici: _iniciDesDeSobre,
        ),
      ),
    );
    if (acceptada != true || !mounted) {
      _c.descarta(lectura);
      return;
    }
    unawaited(_c.accepta(lectura));
  }

  /// Posa a les caselles el que ha canviat sense que ho escrivís ningú.
  void _omple() {
    for (final MapEntry(:key, :value) in _camps.entries) {
      // El que s'escriu ara mateix pot portar espais.
      if (value.text.trim() != _c.camp(key)) value.text = _c.camp(key);
    }
  }

  Future<void> _mesuraAmbMoneda(Zona zona, ImageSource font) async {
    final foto = await ImagePicker().pickImage(
      source: font,
      maxWidth: 2400,
      maxHeight: 2400,
      imageQuality: 95,
    );
    if (foto == null || !mounted) return;
    final mm = await Navigator.of(context).push<double>(
      MaterialPageRoute(
        builder: (_) => PantallaMoneda(
          camiFoto: foto.path,
          zona: _nomZona(zona),
          onInici: _iniciDesDeSobre,
        ),
      ),
    );
    if (mm == null) return;
    final text = mm.toStringAsFixed(1).replaceAll('.', ',');
    _profunditats[zona]!.text = text;
    _c.canviaProfunditat(zona, text, desDeFoto: true);
  }

  void _profunditatDespres() {
    _c.confirmaFlanc();
    setState(() => _pas = 1);
  }

  Future<void> _desa() async {
    if (await _desaRoda() && mounted) Navigator.of(context).pop();
  }

  /// El camí de dalt: el que s'ha escrit es desa abans de marxar.
  Future<void> _vesA(Pas pas) async {
    if (_c.ocupat) return;
    final canviada = jsonEncode(_c.pneumatic.toJson()) != _inicial;
    if ((canviada || _c.fotos.isNotEmpty) && !await _desaRoda()) return;
    if (mounted) Navigator.of(context).pop(pas);
  }

  /// El logotip tocat en una pantalla de sobre: es tanca i la roda es desa.
  void _iniciDesDeSobre() {
    Navigator.of(context).pop();
    unawaited(_vesA(Pas.matricula));
  }

  Future<bool> _desaRoda() async {
    if (!await _c.desa()) return false;
    // Les fotos del flanc van a l'informe en PDF; es queden al mòbil.
    await (await FotosLocals.obre()).desaRoda(
      widget.vehicle.id,
      widget.posicio,
      flanc: [for (final f in _c.fotos) f.cami],
    );
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final flanc = _pas == 0;
    return PopScope(
      canPop: flanc,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _pas = 0);
      },
      child: Scaffold(
        appBar: BarraRodi(onInici: () => _vesA(Pas.matricula)),
        body: ListenableBuilder(
          listenable: _c,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                  children: [
                    RailProgres(
                      progresDe(widget.vehicle, obert: Pas.rodes),
                      onPas: _vesA,
                    ),
                    const SizedBox(height: 16),
                    TitolPantalla(
                      '${flanc ? 'Flanc' : 'Profunditat'} - '
                      '${widget.posicio.nom}',
                      matricula: widget.vehicle.matricula,
                    ),
                    Text(
                      flanc ? 'Pas 1 de 2' : 'Pas 2 de 2',
                      style: const TextStyle(
                        fontFamily: fontSistema,
                        color: ColorsRodi.secundari,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_c.fotos.isNotEmpty) _EstatLectura(_c),
                    if (flanc) ..._flanc() else ..._profunditat(),
                    if (_c.error case final error?) ...[
                      const SizedBox(height: 12),
                      Text(
                        error,
                        style: TextStyle(
                          fontFamily: fontSistema,
                          color: aspecte(Estat.illegal).text,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              PeuAccio(
                text: _c.ocupat
                    ? (_c.llegint ? 'ACABANT DE LLEGIR…' : 'UN MOMENT…')
                    : (flanc ? 'PROFUNDITAT' : 'DESA LA RODA'),
                icona: flanc ? Icons.arrow_forward : Icons.check,
                iconaAlFinal: flanc,
                onPressed: _c.ocupat
                    ? null
                    : (flanc ? _profunditatDespres : _desa),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _flanc() => [
    const SizedBox(height: 12),
    Row(
      spacing: 8,
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _c.ocupat ? null : () => _foto(ImageSource.camera),
            icon: const Icon(Icons.photo_camera),
            label: Text(_c.fotos.isEmpty ? 'FOTO DEL FLANC' : 'UNA ALTRA FOTO'),
          ),
        ),
        IconButton.outlined(
          tooltip: 'Triar de la galeria',
          onPressed: _c.ocupat ? null : () => _foto(ImageSource.gallery),
          icon: const Icon(Icons.photo_library),
        ),
      ],
    ),
    if (_c.fotos.isNotEmpty) ...[
      const SizedBox(height: 12),
      _FotosFlanc(
        fotos: _c.fotos,
        llegint: _c.llegint,
        onTreu: _c.ocupat ? null : _c.treuFoto,
      ),
    ],
    if (_c.alternativesMida.isNotEmpty) ...[
      const SizedBox(height: 8),
      _TriaMida(
        mides: _c.alternativesMida,
        triada: _c.dades?.mida?.toString(),
        onTria: _c.triaMida,
      ),
    ],
    const SizedBox(height: 12),
    Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          children: [
            // La marca no es demana: si l'OCR la llegeix, es desa igualment.
            for (final camp in CampFlanc.values.where(
              (c) => c != CampFlanc.marca,
            ))
              _FilaFlanc(
                camp: camp,
                text: _camps[camp]!,
                dades: _c.dades,
                enabled: !_c.ocupat,
                onCanvia: (text) => _c.canviaCamp(camp, text),
              ),
          ],
        ),
      ),
    ),
  ];

  List<Widget> _profunditat() => [
    const SizedBox(height: 14),
    for (final zona in Zona.values) ...[
      Text(
        _nomZona(zona).toUpperCase(),
        style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.6),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _profunditats[zona],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
        // Sense `always`, el sufix s'amaga mentre la casella és buida.
        decoration: const InputDecoration(
          suffixText: 'mm',
          floatingLabelBehavior: FloatingLabelBehavior.always,
        ),
        onChanged: (text) => _c.canviaProfunditat(zona, text),
      ),
      const SizedBox(height: 8),
      Row(
        spacing: 8,
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _c.ocupat
                  ? null
                  : () => _mesuraAmbMoneda(zona, ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('AMB MONEDA'),
            ),
          ),
          IconButton.outlined(
            tooltip: 'Triar de la galeria',
            onPressed: _c.ocupat
                ? null
                : () => _mesuraAmbMoneda(zona, ImageSource.gallery),
            icon: const Icon(Icons.photo_library),
          ),
        ],
      ),
      const SizedBox(height: 18),
    ],
  ];
}

String _nomZona(Zona zona) => switch (zona) {
  Zona.interior => 'Interior',
  Zona.centre => 'Centre',
  Zona.exterior => 'Exterior',
};
