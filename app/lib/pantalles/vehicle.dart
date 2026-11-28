import 'package:flutter/material.dart';

import '../app.dart';
import '../contracte/model.dart';
import '../core/format.dart';
import '../core/tema.dart';
import '../dades/client_taller.dart';
import '../widgets/xip_estat.dart';
import 'informe.dart';
import 'roda/pantalla_roda.dart';

/// El cotxe vist des de dalt: les quatre rodes, en la posició on són.
class PantallaVehicle extends StatefulWidget {
  const PantallaVehicle({
    super.key,
    required this.serveis,
    required this.vehicle,
  });

  final Serveis serveis;
  final Vehicle vehicle;

  @override
  State<PantallaVehicle> createState() => _PantallaVehicleState();
}

class _PantallaVehicleState extends State<PantallaVehicle> {
  late Vehicle _vehicle = widget.vehicle;
  String? _error;

  /// Torna a llegir el vehicle: un altre mòbil pot haver desat rodes.
  Future<void> _recarrega() async {
    try {
      final vehicle = await widget.serveis.taller.vehicle(_vehicle.id);
      if (!mounted) return;
      setState(() {
        _vehicle = vehicle;
        _error = null;
      });
    } on ErrorTaller catch (e) {
      if (mounted) setState(() => _error = e.missatge);
    }
  }

  Future<void> _obreRoda(Posicio posicio) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PantallaRoda(
          serveis: widget.serveis,
          vehicleId: _vehicle.id,
          posicio: posicio,
          inicial: _vehicle.pneumatics[posicio],
        ),
      ),
    );
    await _recarrega();
  }

  void _obreInforme() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          PantallaInforme(serveis: widget.serveis, vehicleId: _vehicle.id),
    ),
  );

  @override
  Widget build(BuildContext context) {
    Widget roda(Posicio p) => _TargetaRoda(
      posicio: p,
      pneumatic: _vehicle.pneumatics[p],
      onTap: () => _obreRoda(p),
    );
    return Scaffold(
      appBar: AppBar(title: Text(_vehicle.matricula)),
      body: RefreshIndicator(
        onRefresh: _recarrega,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Center(
              child: Text(
                'DAVANT',
                style: TextStyle(
                  color: ColorsRodi.secundari,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              spacing: 12,
              children: [
                Expanded(child: roda(Posicio.de)),
                Expanded(child: roda(Posicio.dd)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              spacing: 12,
              children: [
                Expanded(child: roda(Posicio.pe)),
                Expanded(child: roda(Posicio.pd)),
              ],
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 12),
              Text(error, style: TextStyle(color: aspecte(Estat.illegal).text)),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _vehicle.pneumatics.isEmpty ? null : _obreInforme,
              child: const Text('VEURE INFORME'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TargetaRoda extends StatelessWidget {
  const _TargetaRoda({
    required this.posicio,
    required this.pneumatic,
    required this.onTap,
  });

  final Posicio posicio;
  final Pneumatic? pneumatic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final minima = pneumatic?.profunditatMm?.minima;
    final mida = pneumatic?.flanc?.mida;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Text(
                posicio.nom,
                style: const TextStyle(color: ColorsRodi.secundari),
              ),
              Text(
                minima == null ? '–' : '${formataMm(minima)} mm',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(mida?.toString() ?? 'Sense mida'),
              XipEstat(estatDeProfunditat(minima)),
            ],
          ),
        ),
      ),
    );
  }
}
