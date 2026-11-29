import 'package:flutter/material.dart' hide Text;

import '../../app.dart';
import '../../contracte/model.dart';
import '../../core/format.dart';
import '../../core/progres.dart';
import '../../core/tema.dart';
import '../../dades/taller.dart';
import '../../widgets/barra_rodi.dart';
import '../../widgets/easter_egg.dart'; // Easter egg
import '../../widgets/icona_roda.dart';
import '../../widgets/peu_accio.dart';
import '../../widgets/rail_progres.dart';
import '../../widgets/titol_pantalla.dart';
import '../danys/pantalla_danys.dart';
import '../informe/pantalla_informe.dart';
import '../roda/pantalla_roda.dart';

/// Les quatre rodes col·locades com al cotxe: què falta i què ja està fet.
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

  /// Torna a llegir el vehicle després de fer una roda o els danys.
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
    final desti = await Navigator.of(context).push(
      MaterialPageRoute<Pas>(
        builder: (_) => PantallaRoda(
          serveis: widget.serveis,
          vehicle: _vehicle,
          posicio: posicio,
          pasInicial: profunditat ? 1 : 0,
        ),
      ),
    );
    await _recarrega();
    await _vesA(desti);
  }

  /// El salt des del camí de dalt, fet aquí o demanat per una pantalla de sobre.
  Future<void> _vesA(Pas? pas) async {
    if (!mounted) return;
    switch (pas) {
      case Pas.matricula:
        await Navigator.of(context).maybePop();
      case Pas.danys:
        await _obreDanys();
      case Pas.informe:
        await _obreInforme();
      case Pas.rodes || null:
        break;
    }
  }

  /// Els danys es poden fer encara que faltin rodes: l'informe ensenya el que hi ha.
  /// El botó ho pregunta abans; el camí de dalt hi va directe.
  Future<void> _afegeixDanys() async {
    final incomplet = Posicio.values.any(
      (p) => !_completa(_vehicle.pneumatics[p]),
    );
    if (incomplet && !await _confirmaIncomplet()) return;
    if (mounted) await _obreDanys();
  }

  Future<void> _obreDanys() =>
      _obre((_) => PantallaDanys(serveis: widget.serveis, vehicle: _vehicle));

  Future<void> _obreInforme() =>
      _obre((_) => PantallaInforme(serveis: widget.serveis, vehicle: _vehicle));

  Future<void> _obre(WidgetBuilder pantalla) async {
    final desti = await Navigator.of(context)
        .push(MaterialPageRoute<Pas>(builder: pantalla));
    await _recarrega();
    await _vesA(desti);
  }

  /// Tancar el full sense triar és quedar-se a les rodes.
  Future<bool> _confirmaIncomplet() async {
    final continua = await showModalBottomSheet<bool>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 24, 18, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Estàs segur?',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const Text(
                'Encara falten dades de les rodes.',
                style: TextStyle(
                  fontFamily: fontSistema,
                  color: ColorsRodi.secundari,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('COMPLETAR DADES'),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('CONTINUAR IGUALMENT'),
              ),
            ],
          ),
        ),
      ),
    );
    return continua ?? false;
  }

  @override
  Widget build(BuildContext context) {
    Widget roda(Posicio p) => Expanded(
      child: _Roda(
        posicio: p,
        pneumatic: _vehicle.pneumatics[p],
        onObre: (profunditat) => _obreRoda(p, profunditat: profunditat),
      ),
    );
    Widget eix(String nom, Posicio esquerra, Posicio dreta) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 8),
          child: Text(
            nom,
            style: const TextStyle(
              color: ColorsRodi.secundari,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [roda(esquerra), const SizedBox(width: 12), roda(dreta)],
        ),
      ],
    );
    return Scaffold(
      appBar: const BarraRodi(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: RefreshIndicator(
              color: ColorsRodi.tinta,
              onRefresh: _recarrega,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                children: [
                  RailProgres(progresDe(_vehicle), onPas: _vesA),
                  const SizedBox(height: 16),
                  TitolPantalla('Pneumàtics', matricula: _vehicle.matricula),
                  eix('DAVANT', Posicio.de, Posicio.dd),
                  eix('DARRERE', Posicio.pe, Posicio.pd),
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
                ],
              ),
            ),
          ),
          PeuAccio(
            text: 'AFEGIR DANYS',
            icona: Icons.threesixty,
            onPressed: _afegeixDanys,
          ),
        ],
      ),
    );
  }
}

/// Una roda és completa quan té la mida del flanc i el dibuix.
bool _completa(Pneumatic? pneumatic) =>
    pneumatic?.flanc?.mida != null && pneumatic?.profunditatMm?.minima != null;

/// Una roda del cotxe: el costat i les dues feines, una sota l'altra.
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
    final mida = pneumatic?.flanc?.mida;
    final mm = pneumatic?.profunditatMm?.minima;
    final feta = _completa(pneumatic);
    final costat = switch (posicio) {
      Posicio.de || Posicio.pe => 'Esquerra',
      Posicio.dd || Posicio.pd => 'Dreta',
    };
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: feta ? ColorsRodi.groc : ColorsRodi.linia,
          width: feta ? 3 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: Text(
              costat,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          _Feina(
            icona: const IconaFlanc(color: ColorsRodi.tinta, size: 24),
            nom: 'Flanc',
            resultat: mida?.toString(),
            onTap: () => onObre(false),
          ),
          const Divider(
            height: 1,
            indent: 14,
            endIndent: 14,
            color: ColorsRodi.linia,
          ),
          _Feina(
            icona: const IconaDibuix(color: ColorsRodi.tinta, size: 24),
            nom: 'Dibuix',
            resultat: mm == null ? null : '${formataMm(mm)} mm',
            onTap: () => onObre(true),
          ),
        ],
      ),
    );
  }
}

/// Una feina d'una roda. Per fer: la icona i el nom. Feta: marca groga i el
/// resultat. Tocant-la s'obre en tots dos casos.
class _Feina extends StatelessWidget {
  const _Feina({
    required this.icona,
    required this.nom,
    required this.resultat,
    required this.onTap,
  });

  final Widget icona;
  final String nom;
  final String? resultat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fet = resultat != null;
    return Semantics(
      button: true,
      label: fet ? '$nom fet' : '$nom per fer',
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 76),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: fet ? ColorsRodi.groc : ColorsRodi.fons,
                  foregroundColor: ColorsRodi.tinta,
                  child: fet
                      ? const Icon(Icons.check_rounded, size: 20)
                      : icona,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      resultat ?? nom,
                      style: const TextStyle(
                        fontFamily: fontSistema,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
