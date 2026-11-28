import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app.dart';
import '../../contracte/model.dart';
import '../../core/tema.dart';
import '../../dades/arxiu_fotos.dart';
import '../../flanc/consens.dart';
import '../../flanc/regles.dart' show puntuacioMaxima;
import '../linies/pantalla_linies.dart';
import '../moneda/pantalla_moneda.dart';
import 'controlador_roda.dart';

/// Tot el que es fa davant d'una roda: foto del flanc i tres profunditats.
class PantallaRoda extends StatefulWidget {
  const PantallaRoda({
    super.key,
    required this.serveis,
    required this.vehicleId,
    required this.posicio,
    this.inicial,
  });

  final Serveis serveis;
  final String vehicleId;
  final Posicio posicio;
  final Pneumatic? inicial;

  @override
  State<PantallaRoda> createState() => _PantallaRodaState();
}

class _PantallaRodaState extends State<PantallaRoda> {
  late final ControladorRoda _c = ControladorRoda(
    lector: widget.serveis.lector,
    preparador: widget.serveis.preparador,
    taller: widget.serveis.taller,
    vehicleId: widget.vehicleId,
    posicio: widget.posicio,
    inicial: widget.inicial,
  );
  late final _text = TextEditingController(text: _c.textFlanc);
  late final _profunditats = {
    for (final zona in Zona.values)
      zona: TextEditingController(
        text: switch (_c.profunditat.de(zona)) {
          final mm? => mm.toString().replaceAll('.', ','),
          null => '',
        },
      ),
  };

  @override
  void dispose() {
    _c.dispose();
    _text.dispose();
    for (final camp in _profunditats.values) {
      camp.dispose();
    }
    super.dispose();
  }

  /// Foto → marcar les línies de text → llegir-ho tot.
  Future<void> _foto(ImageSource font) async {
    final foto = await ImagePicker().pickImage(source: font, imageQuality: 95);
    if (foto == null || !mounted) return;
    final franges = await Navigator.of(context).push<List<String>>(
      MaterialPageRoute(builder: (_) => PantallaLinies(camiFoto: foto.path)),
    );
    if (franges == null) return;
    final marca =
        '${widget.posicio.codi}_${DateTime.now().millisecondsSinceEpoch}';
    unawaited(arxivaFoto(foto.path, '$marca.jpg'));
    for (final (i, franja) in franges.indexed) {
      unawaited(arxivaFoto(franja, '${marca}_linia${i + 1}.jpg'));
    }
    await _c.afegeixFoto(foto.path, franges: franges);
    _text.text = _c.textFlanc;
  }

  void _treuFoto(int index) {
    _c.treuFoto(index);
    _text.text = _c.textFlanc;
  }

  Future<void> _mesuraAmbMoneda(Zona zona) async {
    final foto = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 2400,
      maxHeight: 2400,
      imageQuality: 95,
    );
    if (foto == null || !mounted) return;
    final mm = await Navigator.of(context).push<double>(
      MaterialPageRoute(
        builder: (_) =>
            PantallaMoneda(camiFoto: foto.path, zona: _nomZona(zona)),
      ),
    );
    if (mm == null) return;
    final text = mm.toStringAsFixed(1).replaceAll('.', ',');
    _profunditats[zona]!.text = text;
    _c.canviaProfunditat(zona, text, desDeFoto: true);
  }

  Future<void> _desa() async {
    if (await _c.desa() && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.posicio.nom.toUpperCase())),
      body: ListenableBuilder(
        listenable: _c,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _Titol('FLANC'),
            const Text(
              'Feu 2 o 3 fotos de prop: una de la mida (205/55 R16 91V), una del '
              'DOT i una de la marca. Després de cada foto, marqueu amb 3 tocs '
              'la línia de text que voleu llegir. Il·lumineu de costat amb una '
              "llanterna rasant: el relleu es llegeix per l'ombra.",
              style: TextStyle(color: ColorsRodi.secundari),
            ),
            const SizedBox(height: 12),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _c.ocupat
                        ? null
                        : () => _foto(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera),
                    label: Text(
                      _c.fotos.isEmpty ? 'FOTO DEL FLANC' : 'UNA ALTRA FOTO',
                    ),
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'Triar de la galeria',
                  onPressed: _c.ocupat
                      ? null
                      : () => _foto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                ),
              ],
            ),
            if (_c.progres case final progres?) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
              const SizedBox(height: 4),
              Text(progres),
            ],
            if (_c.fotos.isNotEmpty) ...[
              const SizedBox(height: 12),
              _FotosFlanc(
                fotos: _c.fotos,
                onTreu: _c.ocupat ? null : _treuFoto,
              ),
            ],
            if (_c.avis case final avis?) ...[
              const SizedBox(height: 8),
              Text(avis, style: TextStyle(color: aspecte(Estat.canviar).text)),
            ],
            const SizedBox(height: 12),
            _ResumFlanc(_c.dades, combinada: _c.combinada),
            if (_c.alternativesMida.isNotEmpty) ...[
              const SizedBox(height: 8),
              _TriaMida(
                mides: _c.alternativesMida,
                llegida: _c.dades?.mida != null,
                onTria: (mida) {
                  _c.triaMida(mida);
                  _text.text = _c.textFlanc;
                },
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _text,
              onChanged: _c.corregeixText,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Lectura',
                helperText: 'Si hi ha una dada malament, corregiu-la aquí',
              ),
            ),
            const SizedBox(height: 24),
            const _Titol('PROFUNDITAT (MM)'),
            Row(
              spacing: 8,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final zona in Zona.values)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _profunditats[zona],
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.next,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                          decoration: InputDecoration(
                            labelText: _nomZona(zona),
                          ),
                          onChanged: (text) => _c.canviaProfunditat(zona, text),
                        ),
                        TextButton.icon(
                          onPressed: _c.ocupat
                              ? null
                              : () => _mesuraAmbMoneda(zona),
                          icon: const Icon(Icons.photo_camera, size: 18),
                          label: const Text('MONEDA'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            if (_c.error case final error?) ...[
              const SizedBox(height: 12),
              Text(error, style: TextStyle(color: aspecte(Estat.illegal).text)),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _c.ocupat ? null : _desa,
              child: Text(_c.ocupat ? 'UN MOMENT…' : 'DESA LA RODA'),
            ),
          ],
        ),
      ),
    );
  }
}

String _nomZona(Zona zona) => switch (zona) {
  Zona.interior => 'Interior',
  Zona.centre => 'Centre',
  Zona.exterior => 'Exterior',
};

class _Titol extends StatelessWidget {
  const _Titol(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.6),
    ),
  );
}

/// Els camps interpretats. El que falta surt marcat perquè es vegi d'un cop d'ull.
class _ResumFlanc extends StatelessWidget {
  const _ResumFlanc(this.dades, {this.combinada});
  final DadesFlanc? dades;
  final LecturaCombinada? combinada;

  @override
  Widget build(BuildContext context) {
    final d = dades;
    final files = <(String, String?, String?)>[
      ('Mida', d?.mida?.toString(), 'mida'),
      (
        'Càrrega',
        switch (d?.carrega) {
          final c? => '${c.index} (${c.kg} kg)',
          null => null,
        },
        'carrega',
      ),
      (
        'Velocitat',
        switch (d?.velocitat) {
          final v? => '${v.codi} (${v.kmh} km/h)',
          null => null,
        },
        'velocitat',
      ),
      (
        'Fabricació',
        switch (d?.dot) {
          final dot? =>
            'Setmana ${dot.setmana} de ${dot.any} (${dot.edatAnys} ${dot.edatAnys == 1 ? 'any' : 'anys'})',
          null => null,
        },
        'dot',
      ),
      ('Marca', d?.marca, 'marca'),
      if (d != null && d.extres.isNotEmpty)
        ('Altres', d.extres.join(', '), null),
    ];
    final falta = aspecte(Estat.senseDades);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          spacing: 6,
          children: [
            for (final (nom, valor, camp) in files)
              Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(
                      nom,
                      style: const TextStyle(color: ColorsRodi.secundari),
                    ),
                  ),
                  Expanded(
                    child: valor == null
                        ? Row(
                            spacing: 4,
                            children: [
                              Icon(falta.icona, size: 16, color: falta.text),
                              Text(
                                'No llegit',
                                style: TextStyle(color: falta.text),
                              ),
                            ],
                          )
                        : Text(
                            valor,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                  if (combinada case final c?
                      when camp != null && valor != null)
                    _Vots(c.vots[camp] ?? 0, c.fotos),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Quantes fotos coincideixen en un camp. Verd si n'hi ha més d'una.
class _Vots extends StatelessWidget {
  const _Vots(this.vots, this.fotos);
  final int vots;
  final int fotos;

  @override
  Widget build(BuildContext context) {
    final a = aspecte(vots >= 2 ? Estat.correcte : Estat.planificar);
    return Tooltip(
      message: 'Fotos que coincideixen en aquest valor',
      child: Text(
        '$vots/$fotos',
        style: TextStyle(color: a.text, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Les fotos fetes, amb quants camps ha trobat cadascuna i el text que n'ha llegit.
class _FotosFlanc extends StatelessWidget {
  const _FotosFlanc({required this.fotos, required this.onTreu});
  final List<FotoFlanc> fotos;
  final void Function(int)? onTreu;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (i, foto) in fotos.indexed)
          ExpansionTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.file(
                File(foto.cami),
                width: 48,
                height: 48,
                fit: BoxFit.cover,
                cacheWidth: 200,
              ),
            ),
            title: Text(
              'Foto ${i + 1}: ${foto.campsTrobats} de $puntuacioMaxima camps'
              '${foto.franges > 0 ? ' · ${foto.franges} ${foto.franges == 1 ? 'línia' : 'línies'}' : ''}',
            ),
            subtitle: Text(
              foto.text.isEmpty
                  ? 'Cap text llegit'
                  : foto.text.replaceAll('\n', ' '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: IconButton(
              tooltip: 'Treure aquesta foto',
              onPressed: onTreu == null ? null : () => onTreu!(i),
              icon: const Icon(Icons.close),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Image.file(File(foto.cami), cacheWidth: 1200),
              const SizedBox(height: 8),
              SelectableText(foto.text.isEmpty ? '(cap text)' : foto.text),
            ],
          ),
      ],
    ),
  );
}

/// Quan una lletra pot ser més d'una xifra (la S pot ser 5 o 6), el recepcionista
/// mira el pneumàtic i toca la mida bona.
class _TriaMida extends StatelessWidget {
  const _TriaMida({
    required this.mides,
    required this.llegida,
    required this.onTria,
  });
  final List<String> mides;

  /// Fals si la llanta no s'ha llegit i cap opció està triada encara.
  final bool llegida;
  final void Function(String) onTria;

  @override
  Widget build(BuildContext context) => Card(
    color: const Color(0xFFFFF3A8),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            llegida
                ? 'Hi ha una xifra dubtosa a la mida. Mireu el pneumàtic: quina és?'
                : "La mida no s'ha llegit sencera. Toqueu la que hi ha al pneumàtic:",
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, mida) in mides.indexed)
                ChoiceChip(
                  label: Text(mida, style: const TextStyle(fontSize: 18)),
                  selected: llegida && i == 0,
                  onSelected: (_) => onTria(mida),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
