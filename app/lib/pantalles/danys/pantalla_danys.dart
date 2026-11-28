import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app.dart';
import '../../contracte/model.dart';
import '../../core/progres.dart';
import '../../core/tema.dart';
import '../../dades/arxiu_fotos.dart';
import '../../dades/taller.dart';
import '../../widgets/barra_rodi.dart';
import '../../widgets/peu_accio.dart';
import '../../widgets/rail_progres.dart';
import '../informe/pantalla_informe.dart';

/// Fotos manuals del que està malament al cotxe. Van a l'informe.
/// El vídeo de 360° de la presentació encara no es llegeix.
class PantallaDanys extends StatefulWidget {
  const PantallaDanys({
    super.key,
    required this.serveis,
    required this.vehicle,
  });

  final Serveis serveis;
  final Vehicle vehicle;

  @override
  State<PantallaDanys> createState() => _PantallaDanysState();
}

class _PantallaDanysState extends State<PantallaDanys> {
  late Vehicle _vehicle = widget.vehicle;
  final _on = TextEditingController();
  final _que = TextEditingController();
  String? _fotoNova;
  bool _ocupat = false;
  String? _error;

  @override
  void dispose() {
    _on.dispose();
    _que.dispose();
    super.dispose();
  }

  Future<void> _tria(ImageSource font) async {
    final foto = await ImagePicker().pickImage(source: font, imageQuality: 85);
    if (foto == null || !mounted) return;
    setState(() {
      _fotoNova = foto.path;
      _error = null;
    });
  }

  Future<void> _desa() async {
    final zona = _on.text.trim();
    final tipus = _que.text.trim();
    final origen = _fotoNova;
    if (zona.isEmpty || tipus.isEmpty || origen == null) return;
    setState(() {
      _ocupat = true;
      _error = null;
    });
    try {
      final nom =
          'dany_${_vehicle.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final cami = await copiaFoto(origen, nom);
      final vehicle = await widget.serveis.taller.desaVehicle(
        _ambDanys([
          ..._vehicle.danys,
          Dany(zona: zona, tipus: tipus, foto: cami),
        ]),
      );
      if (!mounted) return;
      _on.clear();
      _que.clear();
      setState(() {
        _vehicle = vehicle;
        _fotoNova = null;
      });
    } on ErrorTaller catch (e) {
      if (mounted) setState(() => _error = e.missatge);
    } finally {
      if (mounted) setState(() => _ocupat = false);
    }
  }

  Future<void> _treu(int index) async {
    final danys = [..._vehicle.danys]..removeAt(index);
    setState(() => _ocupat = true);
    try {
      final vehicle = await widget.serveis.taller.desaVehicle(_ambDanys(danys));
      if (mounted) setState(() => _vehicle = vehicle);
    } on ErrorTaller catch (e) {
      if (mounted) setState(() => _error = e.missatge);
    } finally {
      if (mounted) setState(() => _ocupat = false);
    }
  }

  Vehicle _ambDanys(List<Dany> danys) => Vehicle(
    id: _vehicle.id,
    matricula: _vehicle.matricula,
    creat: _vehicle.creat,
    actualitzat: _vehicle.actualitzat,
    pneumatics: _vehicle.pneumatics,
    danys: danys,
  );

  @override
  Widget build(BuildContext context) {
    final pendent = _fotoNova;
    final complet = _on.text.trim().isNotEmpty && _que.text.trim().isNotEmpty;
    return Scaffold(
      appBar: const BarraRodi(),
      body: Column(
        children: [
          RailProgres(progresDe(_vehicle, obert: Pas.danys)),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const Text(
                  'Cos del cotxe',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                ),
                const Text(
                  'Feu una foto de cada cosa que estigui malament. '
                  "S'afegeix a l'informe. El vídeo de 360° vindrà després.",
                  style: TextStyle(color: ColorsRodi.secundari),
                ),
                const SizedBox(height: 14),
                if (_vehicle.danys.isEmpty && pendent == null)
                  const Text('Encara no hi ha cap foto.')
                else
                  for (final (i, dany) in _vehicle.danys.indexed)
                    _FotoDesada(dany, onTreu: _ocupat ? null : () => _treu(i)),
                if (pendent != null) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(pendent),
                      height: 180,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _on,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'On és',
                      helperText: 'Per exemple, porta dreta',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _que,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Què hi ha',
                      helperText: 'Per exemple, ratllada',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _ocupat || !complet ? null : _desa,
                    child: Text(_ocupat ? 'UN MOMENT…' : 'AFEGIR A L\'INFORME'),
                  ),
                  if (!complet)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Digueu on és i què hi ha.',
                        style: TextStyle(color: ColorsRodi.secundari),
                      ),
                    ),
                ] else ...[
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _ocupat ? null : () => _tria(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('FER UNA FOTO'),
                  ),
                ],
                if (_error case final error?) ...[
                  const SizedBox(height: 12),
                  Text(
                    error,
                    style: TextStyle(color: aspecte(Estat.illegal).text),
                  ),
                ],
              ],
            ),
          ),
          PeuAccio(
            text: 'VEURE INFORME',
            icona: Icons.description,
            onPressed: () => Navigator.of(context).push(
              PageRouteBuilder<void>(
                pageBuilder: (_, _, _) =>
                    PantallaInforme(serveis: widget.serveis, vehicle: _vehicle),
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FotoDesada extends StatelessWidget {
  const _FotoDesada(this.dany, {required this.onTreu});

  final Dany dany;
  final VoidCallback? onTreu;

  @override
  Widget build(BuildContext context) {
    final foto = dany.foto;
    final hiHa = foto != null && File(foto).existsSync();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              if (hiHa)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    File(foto),
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                  ),
                )
              else
                const Icon(Icons.photo_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dany.tipus,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      dany.zona,
                      style: const TextStyle(color: ColorsRodi.secundari),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Treure aquesta foto',
                onPressed: onTreu,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
