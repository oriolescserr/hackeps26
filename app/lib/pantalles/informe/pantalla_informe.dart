import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;
import 'package:printing/printing.dart';

import '../../app.dart';
import '../../contracte/model.dart';
import '../../core/format.dart';
import '../../core/progres.dart';
import '../../core/tema.dart';
import '../../dades/baixades.dart';
import '../../dades/recursos_informe.dart';
import '../../informe/regles.dart' show totBe;
import '../../informe/resum.dart';
import '../../widgets/avis_error.dart';
import '../../widgets/barra_rodi.dart';
import '../../widgets/easter_egg.dart'; // Easter egg
import '../../widgets/foto_ampliable.dart';
import '../../widgets/rail_progres.dart';
import '../../widgets/titol_pantalla.dart';
import '../roda/pantalla_roda.dart';

/// L'informe per al client, calculat al mòbil.
/// D'aquí surt el PDF: es comparteix, s'imprimeix o es desa al mòbil.
class PantallaInforme extends StatefulWidget {
  const PantallaInforme({
    super.key,
    required this.serveis,
    required this.vehicle,
    this.desaFitxer = desaTriant,
  });

  final Serveis serveis;
  final Vehicle vehicle;

  /// Deixa triar on es desa i torna el nom, o null si s'ha deixat estar.
  final Future<String?> Function(String nom, String mime, Uint8List bytes)
  desaFitxer;

  @override
  State<PantallaInforme> createState() => _PantallaInformeState();
}

class _PantallaInformeState extends State<PantallaInforme> {
  late Vehicle _vehicle = widget.vehicle;
  late Future<Informe> _informe = _carrega();

  /// El vehicle pot haver canviat des que es va obrir la pantalla.
  Future<Informe> _carrega() async {
    final vehicle = await widget.serveis.taller.vehicle(widget.vehicle.id);
    final informe = await widget.serveis.taller.informe(widget.vehicle.id);
    if (mounted) setState(() => _vehicle = vehicle);
    return informe;
  }

  /// Corregir una roda i tornar a l'informe, ja amb les dades noves.
  Future<void> _editaRoda(Posicio posicio) async {
    final desti = await Navigator.of(context).push(
      MaterialPageRoute<Pas>(
        builder: (_) => PantallaRoda(
          serveis: widget.serveis,
          vehicle: _vehicle,
          posicio: posicio,
        ),
      ),
    );
    if (!mounted) return;
    if (desti != null && desti != Pas.informe) {
      Navigator.of(context).pop(desti);
      return;
    }
    setState(() {
      _pdf = null;
      _informe = _carrega();
    });
  }

  void _editaDanys() => Navigator.of(context).pop(Pas.danys);

  /// El PDF es fa un sol cop per a les tres accions, fins que canvia una dada.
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
      if (on != null) _avisa('JSON desat: $on');
    } on Object catch (e) {
      _avisa("No s'ha pogut desar el JSON: $e");
    }
  }

  Future<void> _ambPdf(Future<void> Function(Uint8List pdf) accio) async {
    if (_fentPdf) return;
    setState(() => _fentPdf = true);
    try {
      final informe = await _informe;
      final pdf = await (_pdf ??= fesInformePdf(_vehicle, informe));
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
    final on = await widget.desaFitxer(_nomFitxer, 'application/pdf', pdf);
    if (on != null) _avisa('PDF desat: $on');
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
                  progresDe(_vehicle, obert: Pas.informe),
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
                      vehicle: _vehicle,
                      onRoda: _editaRoda,
                      onDanys: _editaDanys,
                    ),
                    _ => const Center(child: CircularProgressIndicator()),
                  },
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
              onJson: _baixaJson,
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
    required this.onJson,
  });

  final bool actiu;
  final bool fent;
  final VoidCallback onComparteix;
  final VoidCallback onImprimeix;
  final VoidCallback onDesa;
  final VoidCallback onJson;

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
              for (final (nom, descripcio, icona, accio) in [
                ('IMPRIMIR', 'Imprimir', Icons.print, onImprimeix),
                ('PDF', 'Desar PDF', Icons.download, onDesa),
                ('JSON', 'Desar JSON', Icons.data_object, onJson),
              ])
                Expanded(
                  child: Tooltip(
                    message: descripcio,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                      ),
                      onPressed: actiu ? accio : null,
                      icon: Icon(icona, size: 20),
                      label: FittedBox(fit: BoxFit.scaleDown, child: Text(nom)),
                    ),
                  ),
                ),
            ],
          ),
          FilledButton.icon(
            onPressed: actiu ? onComparteix : null,
            icon: const Icon(Icons.share),
            label: Text(fent ? 'UN MOMENT…' : "COMPARTIR L'INFORME"),
          ),
        ],
      ),
    ),
  );
}

/// Primer l'estat i què falta; a sota, cada part amb el llapis per corregir-la.
class _Contingut extends StatelessWidget {
  const _Contingut(
    this.informe, {
    required this.vehicle,
    required this.onRoda,
    required this.onDanys,
  });

  final Informe informe;
  final Vehicle vehicle;
  final ValueChanged<Posicio> onRoda;
  final VoidCallback onDanys;

  @override
  Widget build(BuildContext context) {
    final recomanacions = [
      ...informe.recomanacions,
      for (final p in Posicio.values)
        for (final avis in informe.pneumatics[p]?.avisos ?? const <String>[])
          '${p.nom}: $avis',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TitolPantalla('Informe', matricula: informe.matricula),
        const SizedBox(height: 10),
        _Estat(resumInforme(vehicle, informe)),
        if (avisFalten(vehicle) case final avis?) ...[
          const SizedBox(height: 8),
          AvisError(avis),
        ],
        const _CapTaula(),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final p in Posicio.values) ...[
                if (p.index > 0) const _Ratlla(),
                _Roda(
                  posicio: p,
                  pneumatic: vehicle.pneumatics[p],
                  estat: estatRoda(
                    vehicle.pneumatics[p],
                    informe.pneumatics[p],
                  ),
                  onEdita: () => onRoda(p),
                ),
              ],
            ],
          ),
        ),
        const _Seccio('DANYS'),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              if (vehicle.danys.isEmpty)
                _Fila(
                  icona: const Icon(Icons.threesixty, size: 20),
                  text: 'Cap dany apuntat',
                  accio: 'Editar els danys',
                  onTap: onDanys,
                ),
              for (final (i, dany) in vehicle.danys.indexed) ...[
                if (i > 0) const _Ratlla(),
                _Fila(
                  icona: _FotoDany(dany),
                  text: dany.tipus,
                  detall: dany.zona,
                  accio: 'Editar els danys',
                  onTap: onDanys,
                ),
              ],
            ],
          ),
        ),
        if (recomanacions.isNotEmpty) ...[
          const _Seccio('RECOMANACIONS'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                spacing: 6,
                children: [
                  for (final r in recomanacions)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 10,
                      children: [
                        Icon(
                          r == totBe ? Icons.check_rounded : Icons.build,
                          size: 16,
                          color: ColorsRodi.secundari,
                        ),
                        Expanded(
                          child: Text(
                            r,
                            style: const TextStyle(
                              fontFamily: fontSistema,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// L'estat del cotxe, la peça de carbó de la pantalla.
class _Estat extends StatelessWidget {
  const _Estat(this.resum);

  final Resum resum;

  @override
  Widget build(BuildContext context) {
    final a = aspecte(resum.estat);
    // Els danys no són del semàfor dels pneumàtics: van en el groc de Rodi.
    final danys = resum.titol == titolDanys;
    return Card(
      color: ColorsRodi.tinta,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          spacing: 12,
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: danys ? ColorsRodi.groc : a.fons,
              child: Icon(
                a.icona,
                size: 26,
                color: danys ? ColorsRodi.tinta : a.text,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    resum.titol,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    resum.detall,
                    style: const TextStyle(
                      fontFamily: fontSistema,
                      color: Colors.white,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Seccio extends StatelessWidget {
  const _Seccio(this.nom);

  final String nom;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 6),
    child: Text(
      nom,
      style: const TextStyle(
        color: ColorsRodi.secundari,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    ),
  );
}

class _Ratlla extends StatelessWidget {
  const _Ratlla();

  @override
  Widget build(BuildContext context) => const Divider(
    height: 1,
    indent: 12,
    endIndent: 12,
    color: ColorsRodi.linia,
  );
}

/// Les columnes de la taula: el nom de la secció fa de títol de la primera.
class _CapTaula extends StatelessWidget {
  const _CapTaula();

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      Expanded(flex: _flexNom, child: _Seccio('PNEUMÀTICS')),
      Expanded(
        flex: _flexFlanc,
        child: Padding(
          padding: EdgeInsets.only(left: 8),
          child: _Seccio('FLANC'),
        ),
      ),
      Expanded(
        flex: _flexDibuix,
        child: Padding(
          padding: EdgeInsets.only(left: 8),
          child: _Seccio('DIBUIX'),
        ),
      ),
      SizedBox(width: _ampleLlapis),
    ],
  );
}

const _flexNom = 12;
const _flexFlanc = 12;
const _flexDibuix = 10;
const _ampleLlapis = 44.0;

/// Una roda resumida en una fila: si està bé, el flanc i el dibuix.
class _Roda extends StatelessWidget {
  const _Roda({
    required this.posicio,
    required this.pneumatic,
    required this.estat,
    required this.onEdita,
  });

  final Posicio posicio;
  final Pneumatic? pneumatic;
  final Estat estat;
  final VoidCallback onEdita;

  @override
  Widget build(BuildContext context) {
    final mida = pneumatic?.flanc?.mida;
    final mm = pneumatic?.profunditatMm?.minima;
    final nom = posicio.nom.toLowerCase();
    final [eix, costat] = switch (posicio) {
      Posicio.de => ['Davant', 'esquerra'],
      Posicio.dd => ['Davant', 'dreta'],
      Posicio.pe => ['Darrere', 'esquerra'],
      Posicio.pd => ['Darrere', 'dreta'],
    };
    final fila = Row(
      children: [
        Expanded(
          flex: _flexNom,
          child: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Row(
              spacing: 10,
              children: [
                _Marca(estat),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text.rich(
                      TextSpan(
                        text: eix,
                        style: const TextStyle(
                          fontFamily: fontSistema,
                          fontSize: 14,
                          height: 1.2,
                          fontWeight: FontWeight.w600,
                        ),
                        children: [
                          TextSpan(
                            text: '\n$costat',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: ColorsRodi.secundari,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(flex: _flexFlanc, child: _Dada(mida?.toString())),
        Expanded(
          flex: _flexDibuix,
          child: _Dada(mm == null ? null : '${formataMm(mm)} mm'),
        ),
        const SizedBox(
          width: _ampleLlapis,
          child: Icon(Icons.edit, size: 20, color: ColorsRodi.secundari),
        ),
      ],
    );
    return Semantics(
      button: true,
      hint: 'Editar la roda, $nom',
      child: InkWell(
        onTap: onEdita,
        child: SizedBox(height: 52, child: fila),
      ),
    );
  }
}

/// Un tic si la roda està bé, la icona del semàfor si no, i un cercle gris buit
/// mentre falten dades.
class _Marca extends StatelessWidget {
  const _Marca(this.estat);

  final Estat estat;

  @override
  Widget build(BuildContext context) {
    final a = aspecte(estat);
    return estat == Estat.senseDades
        ? const Icon(
            Icons.circle_outlined,
            size: 22,
            color: ColorsRodi.apagat,
            semanticLabel: 'Falten dades',
          )
        : Icon(a.icona, size: 22, color: a.text, semanticLabel: a.paraula);
  }
}

/// Una dada d'una roda. Si falta, un guió apagat.
class _Dada extends StatelessWidget {
  const _Dada(this.text);

  final String? text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 8),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        text ?? '–',
        maxLines: 1,
        softWrap: false,
        semanticsLabel: text ?? 'per fer',
        style: TextStyle(
          fontFamily: fontSistema,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: text == null ? ColorsRodi.secundari : null,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ),
  );
}

/// Els danys, un per fila. Tota la fila porta on s'editen; el llapis ho diu.
class _Fila extends StatelessWidget {
  const _Fila({
    required this.icona,
    required this.text,
    required this.accio,
    required this.onTap,
    this.detall,
  });

  final Widget icona;
  final String text;
  final String? detall;

  /// El que fa tocar-la, per al lector de pantalla.
  final String accio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    hint: accio,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 2),
          child: Row(
            spacing: 10,
            children: [
              icona,
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: text,
                    style: const TextStyle(
                      fontFamily: fontSistema,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    children: [
                      if (detall case final detall?)
                        TextSpan(
                          text: '  $detall',
                          style: const TextStyle(
                            fontWeight: FontWeight.w400,
                            color: ColorsRodi.secundari,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const Icon(Icons.edit, size: 20, color: ColorsRodi.secundari),
            ],
          ),
        ),
      ),
    ),
  );
}

/// La foto d'un dany, que es pot ampliar, o la icona si ja no hi és.
class _FotoDany extends StatelessWidget {
  const _FotoDany(this.dany);

  final Dany dany;

  @override
  Widget build(BuildContext context) {
    final foto = dany.foto;
    if (foto == null || !File(foto).existsSync()) {
      return const Icon(Icons.photo_outlined, color: ColorsRodi.secundari);
    }
    return FotoAmpliable(
      foto,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(File(foto), width: 44, height: 44, fit: BoxFit.cover),
      ),
    );
  }
}
