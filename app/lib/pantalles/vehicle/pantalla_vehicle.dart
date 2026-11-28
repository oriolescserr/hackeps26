import 'package:flutter/material.dart';

import '../../app.dart';
import '../../contracte/model.dart';
import '../../core/format.dart';
import '../../core/progres.dart';
import '../../core/tema.dart';
import '../../dades/client_taller.dart';
import '../../widgets/barra_rodi.dart';
import '../../widgets/peu_accio.dart';
import '../../widgets/rail_progres.dart';
import '../danys/pantalla_danys.dart';
import '../roda/pantalla_roda.dart';

/// Les quatre rodes, cadascuna amb el flanc i el dibuix.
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

  Future<void> _obreRoda(Posicio posicio, {required bool profunditat}) async {
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => PantallaRoda(
          serveis: widget.serveis,
          vehicle: _vehicle,
          posicio: posicio,
          pasInicial: profunditat ? 1 : 0,
        ),
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );
    await _recarrega();
  }

  Future<void> _obreDanys() async {
    if (!rodesFetes(_vehicle)) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            PantallaDanys(serveis: widget.serveis, vehicle: _vehicle),
      ),
    );
    await _recarrega();
  }

  @override
  Widget build(BuildContext context) {
    Widget roda(Posicio p) => _Roda(
      posicio: p,
      pneumatic: _vehicle.pneumatics[p],
      onObre: (profunditat) => _obreRoda(p, profunditat: profunditat),
    );
    final rodesOk = rodesFetes(_vehicle);
    return Scaffold(
      appBar: const BarraRodi(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RailProgres(progresDe(_vehicle)),
          Expanded(
            child: RefreshIndicator(
              color: ColorsRodi.tinta,
              onRefresh: _recarrega,
              child: LayoutBuilder(
                builder: (context, caixa) => ListView(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  children: [
                    Text(
                      formataMatricula(_vehicle.matricula),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                        letterSpacing: 1,
                      ),
                    ),
                    const Text(
                      'Toqueu el flanc o el dibuix de cada roda.',
                      style: TextStyle(color: ColorsRodi.secundari),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: (caixa.maxHeight - 72).clamp(340.0, 560.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                Expanded(child: roda(Posicio.de)),
                                const SizedBox(height: 10),
                                Expanded(child: roda(Posicio.pe)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              children: [
                                Expanded(child: roda(Posicio.dd)),
                                const SizedBox(height: 10),
                                Expanded(child: roda(Posicio.pd)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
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
            ),
          ),
          if (rodesOk)
            PeuAccio(
              text: 'AFEGIR DANYS',
              icona: Icons.photo_camera_outlined,
              onPressed: _obreDanys,
            ),
        ],
      ),
    );
  }
}

/// Una roda del cotxe: el lloc, i dos botons grans (flanc i dibuix).
class _Roda extends StatelessWidget {
  const _Roda({
    required this.posicio,
    required this.pneumatic,
    required this.onObre,
  });

  final Posicio posicio;
  final Pneumatic? pneumatic;
  final void Function(bool profunditat) onObre;

  @override
  Widget build(BuildContext context) {
    final flancFet = pneumatic?.flanc?.mida != null;
    final mm = pneumatic?.profunditatMm?.minima;
    final dibuixFet = mm != null;
    final (sobre, sota) = switch (posicio) {
      Posicio.de => ('Davant', 'esquerre'),
      Posicio.dd => ('Davant', 'dreta'),
      Posicio.pe => ('Darrere', 'esquerre'),
      Posicio.pd => ('Darrere', 'dreta'),
    };
    final vora = flancFet && dibuixFet
        ? ColorsRodi.groc
        : (flancFet || dibuixFet ? ColorsRodi.tinta : ColorsRodi.linia);
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: vora, width: flancFet && dibuixFet ? 3 : 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Text(
              '$sobre\n$sota',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                height: 1.05,
              ),
            ),
          ),
          Expanded(
            child: _Part(
              nom: 'Flanc',
              fet: flancFet,
              detall: flancFet ? 'Fet' : 'Falta',
              onTap: () => onObre(false),
            ),
          ),
          const Divider(height: 1, color: ColorsRodi.linia),
          Expanded(
            child: _Part(
              nom: 'Dibuix',
              fet: dibuixFet,
              detall: mm == null ? 'Falta' : '${formataMm(mm)} mm',
              onTap: () => onObre(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _Part extends StatelessWidget {
  const _Part({
    required this.nom,
    required this.fet,
    required this.detall,
    required this.onTap,
  });

  final String nom;
  final bool fet;
  final String detall;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = fet ? ColorsRodi.tinta : ColorsRodi.secundari;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Icon(
              fet ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 26,
              color: fet ? ColorsRodi.tinta : ColorsRodi.apagat,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nom,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    detall,
                    style: TextStyle(
                      color: color,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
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
