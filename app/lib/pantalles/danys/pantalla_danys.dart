import 'dart:async';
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
import '../../widgets/foto_ampliable.dart';
import '../../widgets/peu_accio.dart';
import '../../widgets/rail_progres.dart';
import '../../widgets/titol_pantalla.dart';
import '../informe/pantalla_informe.dart';
import 'controlador_volta.dart';
import 'pantalla_encercla.dart';

/// El que està malament al cotxe: el que troba el vídeo de 360° i el que s'afegeix
/// a mà amb una foto. La llista que queda va a l'informe.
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

  /// La foto per afegir: tal com s'ha fet i, si s'ha encerclat, marcada.
  String? _original;
  String? _fotoNova;
  Rect? _zona;
  bool _ocupat = false;
  String? _error;

  late final _volta = widget.serveis.voltes?.de(widget.vehicle.id);
  bool _miraven = false;

  @override
  void initState() {
    super.initState();
    _miraven = _volta?.mirant ?? false;
    _volta?.addListener(_haCanviatLaVolta);
    // El vídeo pot haver acabat després que ens passessin el vehicle.
    unawaited(_recarrega());
  }

  void _haCanviatLaVolta() {
    final mira = _volta!.mirant;
    if (_miraven && !mira) unawaited(_recarrega());
    _miraven = mira;
  }

  Future<void> _recarrega() async {
    try {
      final v = await widget.serveis.taller.vehicle(widget.vehicle.id);
      if (mounted) setState(() => _vehicle = v);
    } on ErrorTaller {
      // Encara no s'ha desat mai: val el que ens han passat.
    }
  }

  @override
  void dispose() {
    _volta?.removeListener(_haCanviatLaVolta);
    _on.dispose();
    _que.dispose();
    super.dispose();
  }

  Future<void> _tria(ImageSource font) async {
    final foto = await ImagePicker().pickImage(source: font, imageQuality: 85);
    if (foto == null || !mounted) return;
    await _encercla(foto.path);
  }

  /// Marca on és el desperfecte. Enrere deixa les coses com eren.
  Future<void> _encercla(String original) async {
    final marcada = await Navigator.of(context).push<FotoEncerclada>(
      MaterialPageRoute(
        builder: (_) => PantallaEncercla(
          camiFoto: original,
          inicial: original == _original ? _zona : null,
        ),
      ),
    );
    if (marcada == null || !mounted) return;
    setState(() {
      _original = original;
      _fotoNova = marcada.cami;
      _zona = marcada.zona;
      _error = null;
    });
  }

  /// Grava o tria la volta, la mira i posa a la llista el que hi troba.
  Future<void> _mira(ControladorVolta volta, ImageSource font) async {
    if (widget.serveis.voltes!.ocupadaPerUnAltre(widget.vehicle.id)) {
      setState(
        () =>
            _error = "Encara es mira el vídeo d'un altre vehicle. Espereu-vos.",
      );
      return;
    }
    final hiEren = _vehicle.danys.where((d) => d.origen == 'detector').length;
    if (hiEren > 0 && !await _confirmaSubstituir(hiEren)) return;
    final video = await ImagePicker().pickVideo(
      source: font,
      maxDuration: const Duration(seconds: 90),
    );
    if (video == null || !mounted) return;
    setState(() => _error = null);
    await volta.mira(video.path);
    if (font == ImageSource.camera) {
      // La gravació és temporal: només en queden els fotogrames dels danys.
      try {
        await File(video.path).delete();
      } on FileSystemException catch (e) {
        debugPrint("No s'ha pogut esborrar la gravació: $e");
      }
    }
  }

  Future<bool> _confirmaSubstituir(int quants) async {
    final si = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Un altre vídeo?'),
        content: Text(
          quants == 1
              ? "Es traurà el dany que va trobar l'anterior. Els fets a mà es queden."
              : "Es trauran els $quants danys que va trobar l'anterior. "
                    'Els fets a mà es queden.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('DEIXAR-HO'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('CONTINUAR'),
          ),
        ],
      ),
    );
    return si ?? false;
  }

  Future<void> _obreInforme() async {
    final desti = await Navigator.of(context).push(
      MaterialPageRoute<Pas>(
        builder: (_) =>
            PantallaInforme(serveis: widget.serveis, vehicle: _vehicle),
      ),
    );
    // L'informe demana un altre pas: el resol la pantalla del vehicle.
    if (mounted && desti != null && desti != Pas.danys) {
      Navigator.of(context).pop(desti);
      return;
    }
    // Des de l'informe es poden haver corregit rodes.
    await _recarrega();
  }

  void _vesA(Pas pas) {
    if (_ocupat) return;
    switch (pas) {
      case Pas.danys:
        break;
      case Pas.informe:
        // Com el botó: no mentre es mira el vídeo.
        if (!(_volta?.mirant ?? false)) unawaited(_obreInforme());
      case Pas.matricula || Pas.rodes:
        Navigator.of(context).pop(pas);
    }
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

  Future<void> _treu(int index) =>
      _desaDanys([..._vehicle.danys]..removeAt(index));

  Future<void> _desaDanys(List<Dany> danys) async {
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
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              children: [
                RailProgres(
                  progresDe(_vehicle, obert: Pas.danys),
                  onPas: _vesA,
                ),
                const SizedBox(height: 16),
                TitolPantalla('Danys', matricula: _vehicle.matricula),
                const SizedBox(height: 36),
                if (pendent == null) ...[
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _ocupat
                              ? null
                              : () => _tria(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera),
                          label: const Text('AFEGIR UN DESPERFECTE'),
                        ),
                      ),
                      IconButton.outlined(
                        tooltip: 'Triar una foto de la galeria',
                        onPressed: _ocupat
                            ? null
                            : () => _tria(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                if (_volta case final volta?)
                  _Volta(
                    volta,
                    ocupat: _ocupat,
                    onVideo: (font) => _mira(volta, font),
                  ),
                if (_error case final error?) ...[
                  const SizedBox(height: 12),
                  Text(
                    error,
                    style: TextStyle(
                      fontFamily: fontSistema,
                      color: aspecte(Estat.illegal).text,
                    ),
                  ),
                ],
                if (pendent != null) ...[
                  const SizedBox(height: 14),
                  FotoAmpliable(
                    pendent,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      // Sencera: que no es talli l'anella.
                      child: Image.file(
                        File(pendent),
                        height: 180,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _ocupat ? null : () => _encercla(_original!),
                    icon: const Icon(Icons.gesture),
                    label: Text(
                      _zona == null ? 'ENCERCLAR' : 'ENCERCLAR DE NOU',
                    ),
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
                  TextField(
                    controller: _on,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'On és',
                      helperText: 'Per exemple, porta dreta',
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
                        style: TextStyle(
                          fontFamily: fontSistema,
                          color: ColorsRodi.secundari,
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: 14),
                for (final (i, dany) in _vehicle.danys.indexed)
                  _FotoDesada(dany, onTreu: _ocupat ? null : () => _treu(i)),
              ],
            ),
          ),
          ListenableBuilder(
            listenable: Listenable.merge([_volta]),
            builder: (context, _) => PeuAccio(
              text: 'VEURE INFORME',
              icona: Icons.description,
              onPressed: _volta?.mirant ?? false ? null : _obreInforme,
            ),
          ),
        ],
      ),
    );
  }
}

/// Gravar la volta o triar-la de la galeria, i el progrés mentre es mira.
class _Volta extends StatelessWidget {
  const _Volta(this.volta, {required this.ocupat, required this.onVideo});

  final ControladorVolta volta;
  final bool ocupat;
  final ValueChanged<ImageSource> onVideo;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: volta,
    builder: (context, _) {
      if (volta.mirant) {
        final p = volta.progres;
        return Row(
          spacing: 16,
          children: [
            SizedBox.square(
              dimension: 48,
              child: CircularProgressIndicator(
                value: p == null ? null : p.fets / p.total,
                strokeWidth: 6,
                color: ColorsRodi.groc,
                backgroundColor: ColorsRodi.linia,
              ),
            ),
            Expanded(
              child: Text(
                p == null
                    ? 'Preparant el vídeo…'
                    : '${p.fets} de ${p.total} fotogrames. Mentrestant podeu '
                          'fer les rodes.',
                style: estilSistema,
              ),
            ),
            TextButton(
              onPressed: volta.cancella,
              child: const Text('CANCEL·LAR'),
            ),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: ocupat ? null : () => onVideo(ImageSource.camera),
                  icon: const Icon(Icons.videocam),
                  label: const Text('GRAVAR LA VOLTA'),
                ),
              ),
              IconButton.outlined(
                tooltip: 'Triar un vídeo de la galeria',
                onPressed: ocupat ? null : () => onVideo(ImageSource.gallery),
                icon: const Icon(Icons.video_library),
              ),
            ],
          ),
          if (volta.missatge case final text?) Text(text, style: estilSistema),
        ],
      );
    },
  );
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
                FotoAmpliable(
                  foto,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(foto),
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                    ),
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
                      style: const TextStyle(
                        fontFamily: fontSistema,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      dany.zona,
                      style: const TextStyle(
                        fontFamily: fontSistema,
                        color: ColorsRodi.secundari,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Treure aquest dany',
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
