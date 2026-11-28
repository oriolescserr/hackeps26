import 'dart:io';

import 'package:flutter/material.dart';

import '../../app.dart';
import '../../contracte/model.dart';
import '../../core/format.dart';
import '../../core/progres.dart';
import '../../core/tema.dart';
import '../../widgets/barra_rodi.dart';
import '../../widgets/rail_progres.dart';
import '../../widgets/xip_estat.dart';

/// L'informe per al client. El calcula el servidor: és el mateix que surt a la
/// pàgina del taller. Sense servidor, el calcula el mòbil amb les mateixes regles.
class PantallaInforme extends StatefulWidget {
  const PantallaInforme({
    super.key,
    required this.serveis,
    required this.vehicle,
  });

  final Serveis serveis;
  final Vehicle vehicle;

  @override
  State<PantallaInforme> createState() => _PantallaInformeState();
}

class _PantallaInformeState extends State<PantallaInforme> {
  late final Future<Informe> _informe = widget.serveis.taller.informe(
    widget.vehicle.id,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BarraRodi(titol: 'INFORME'),
      body: Column(
        children: [
          RailProgres(progresDe(widget.vehicle, obert: Pas.informe)),
          Expanded(
            child: FutureBuilder<Informe>(
              future: _informe,
              builder: (context, estat) => switch (estat) {
                AsyncSnapshot(:final error?) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('$error'),
                ),
                AsyncSnapshot(data: final informe?) => _Contingut(
                  informe,
                  danys: widget.vehicle.danys,
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Contingut extends StatelessWidget {
  const _Contingut(this.informe, {required this.danys});
  final Informe informe;
  final List<Dany> danys;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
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
        for (final posicio in Posicio.values)
          _FilaPneumatic(posicio, informe.pneumatics[posicio]),
        const SizedBox(height: 16),
        const Text(
          'DEL COTXE',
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
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    File(foto),
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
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
