import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

import '../../app.dart';
import '../../contracte/model.dart';
import '../../core/format.dart';
import '../../core/progres.dart';
import '../../core/tema.dart';
import '../../dades/baixades.dart';
import '../../dades/recursos_informe.dart';
import '../../widgets/barra_rodi.dart';
import '../../widgets/foto_ampliable.dart';
import '../../widgets/rail_progres.dart';
import '../../widgets/titol_pantalla.dart';
import '../../widgets/xip_estat.dart';

/// L'informe per al client, calculat al mòbil.
/// D'aquí surt el PDF: es comparteix, s'imprimeix o es desa al mòbil.
class PantallaInforme extends StatefulWidget {
  const PantallaInforme({
    super.key,
    required this.serveis,
    required this.vehicle,
    this.desaFitxer = desaBaixada,
  });

  final Serveis serveis;
  final Vehicle vehicle;

  /// Desa un fitxer al mòbil i torna on ha quedat.
  final Future<String> Function(String nom, String mime, Uint8List bytes)
  desaFitxer;

  @override
  State<PantallaInforme> createState() => _PantallaInformeState();
}

class _PantallaInformeState extends State<PantallaInforme> {
  late final Future<Informe> _informe = widget.serveis.taller.informe(
    widget.vehicle.id,
  );

  /// El PDF es fa un sol cop i serveix per a les tres accions.
  Future<Uint8List>? _pdf;
  bool _fentPdf = false;

  String get _nomBase {
    final ara = DateTime.now();
    return 'informe_${widget.vehicle.matricula}_'
        '${ara.year}${ara.month.toString().padLeft(2, '0')}'
        '${ara.day.toString().padLeft(2, '0')}';
  }

  String get _nomFitxer => '$_nomBase.pdf';

  /// Les dades del vehicle, amb la forma de contracte/vehicle.exemple.json.
  Future<void> _baixaJson() async {
    try {
      final vehicle = await widget.serveis.taller.vehicle(widget.vehicle.id);
      final text = const JsonEncoder.withIndent('  ').convert(vehicle.toJson());
      final on = await widget.desaFitxer(
        '$_nomBase.json',
        'application/json',
        utf8.encode(text),
      );
      _avisa('JSON desat a $on');
    } on Object catch (e) {
      _avisa("No s'ha pogut desar el JSON: $e");
    }
  }

  Future<void> _ambPdf(Future<void> Function(Uint8List pdf) accio) async {
    if (_fentPdf) return;
    setState(() => _fentPdf = true);
    try {
      final informe = await _informe;
      final pdf = await (_pdf ??= fesInformePdf(widget.vehicle, informe));
      await accio(pdf);
    } on Object catch (e) {
      _pdf = null;
      _avisa("No s'ha pogut fer el PDF: $e");
    } finally {
      if (mounted) setState(() => _fentPdf = false);
    }
  }

  void _avisa(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _comparteix() =>
      _ambPdf((pdf) => Printing.sharePdf(bytes: pdf, filename: _nomFitxer));

  Future<void> _imprimeix() => _ambPdf(
    (pdf) => Printing.layoutPdf(name: _nomFitxer, onLayout: (_) async => pdf),
  );

  Future<void> _desa() => _ambPdf((pdf) async {
    final dir =
        await getDownloadsDirectory() ??
        await getApplicationDocumentsDirectory();
    final fitxer = File('${dir.path}/$_nomFitxer');
    await fitxer.writeAsBytes(pdf);
    _avisa('PDF desat a ${fitxer.path}');
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BarraRodi(),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
              children: [
                RailProgres(
                  progresDe(widget.vehicle, obert: Pas.informe),
                  onPas: (pas) {
                    if (pas != Pas.informe) Navigator.of(context).pop(pas);
                  },
                ),
                const SizedBox(height: 16),
                FutureBuilder<Informe>(
                  future: _informe,
                  builder: (context, estat) => switch (estat) {
                    AsyncSnapshot(:final error?) => Text('$error'),
                    AsyncSnapshot(data: final informe?) => _Contingut(
                      informe,
                      danys: widget.vehicle.danys,
                    ),
                    _ => const Center(child: CircularProgressIndicator()),
                  },
                ),
                const SizedBox(height: 16),
                Center(
                  child: TextButton.icon(
                    onPressed: _baixaJson,
                    style: TextButton.styleFrom(
                      foregroundColor: ColorsRodi.secundari,
                    ),
                    icon: const Icon(Icons.data_object, size: 18),
                    label: const Text('Descarregar JSON'),
                  ),
                ),
              ],
            ),
          ),
          FutureBuilder<Informe>(
            future: _informe,
            builder: (context, estat) => _PeuPdf(
              actiu: estat.hasData && !_fentPdf,
              fent: _fentPdf,
              onComparteix: _comparteix,
              onImprimeix: _imprimeix,
              onDesa: _desa,
            ),
          ),
        ],
      ),
    );
  }
}

/// Les accions del PDF, a l'abast del polze: compartir és la principal.
class _PeuPdf extends StatelessWidget {
  const _PeuPdf({
    required this.actiu,
    required this.fent,
    required this.onComparteix,
    required this.onImprimeix,
    required this.onDesa,
  });

  final bool actiu;
  final bool fent;
  final VoidCallback onComparteix;
  final VoidCallback onImprimeix;
  final VoidCallback onDesa;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: actiu ? onImprimeix : null,
                  icon: const Icon(Icons.print),
                  label: const Text('IMPRIMIR'),
                ),
              ),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: actiu ? onDesa : null,
                  icon: const Icon(Icons.download),
                  label: const Text('DESAR PDF'),
                ),
              ),
            ],
          ),
          FilledButton.icon(
            onPressed: actiu ? onComparteix : null,
            icon: const Icon(Icons.share),
            iconAlignment: IconAlignment.end,
            label: Text(fent ? 'UN MOMENT…' : "COMPARTIR L'INFORME"),
          ),
        ],
      ),
    ),
  );
}

class _Contingut extends StatelessWidget {
  const _Contingut(this.informe, {required this.danys});
  final Informe informe;
  final List<Dany> danys;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TitolPantalla('Informe', matricula: informe.matricula),
        const SizedBox(height: 12),
        Card(
          color: ColorsRodi.tinta,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    formataMatricula(informe.matricula),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                XipEstat(informe.estatGeneral),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Només les rodes fetes; les que falten surten al final.
        for (final posicio in Posicio.values)
          if (informe.pneumatics[posicio] case final p?)
            _FilaPneumatic(posicio, p),
        if (informe.pneumatics.isEmpty)
          const Text(
            "Encara no s'ha fet cap roda.",
            style: TextStyle(color: ColorsRodi.secundari),
          ),
        const SizedBox(height: 16),
        const Text(
          'DANYS',
          style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.6),
        ),
        const SizedBox(height: 8),
        if (danys.isEmpty)
          const Text(
            'Cap foto de danys.',
            style: TextStyle(color: ColorsRodi.secundari),
          )
        else
          for (final dany in danys) _FilaDany(dany),
        const SizedBox(height: 16),
        const Text(
          'RECOMANACIONS',
          style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.6),
        ),
        const SizedBox(height: 8),
        for (final r in informe.recomanacions)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('• $r', style: const TextStyle(fontSize: 16)),
          ),
        if (informe.falten.isNotEmpty)
          Text(
            'Falten: ${informe.falten.map((p) => p.nom.toLowerCase()).join(', ')}.',
            style: const TextStyle(color: ColorsRodi.secundari),
          ),
      ],
    );
  }
}

class _FilaPneumatic extends StatelessWidget {
  const _FilaPneumatic(this.posicio, this.informe);
  final Posicio posicio;
  final InformePneumatic? informe;

  @override
  Widget build(BuildContext context) {
    final mm = informe?.profunditatMinimaMm;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(posicio.nom),
      subtitle: (informe?.avisos.isEmpty ?? true)
          ? null
          : Text(informe!.avisos.join('\n')),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          Text(
            mm == null ? '–' : '${formataMm(mm)} mm',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          XipEstat(informe?.estat ?? Estat.senseDades),
        ],
      ),
    );
  }
}

class _FilaDany extends StatelessWidget {
  const _FilaDany(this.dany);

  final Dany dany;

  @override
  Widget build(BuildContext context) {
    final foto = dany.foto;
    final hiHa = foto != null && File(foto).existsSync();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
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
                      width: 72,
                      height: 72,
                      fit: BoxFit.cover,
                    ),
                  ),
                )
              else
                const Icon(Icons.photo_outlined, color: ColorsRodi.secundari),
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
            ],
          ),
        ),
      ),
    );
  }
}
