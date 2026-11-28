import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../contracte/model.dart';
import '../../core/progres.dart';
import '../../core/salutacio.dart';
import '../../core/tema.dart';
import '../../dades/client_taller.dart';
import '../../widgets/barra_rodi.dart';
import '../vehicle/pantalla_vehicle.dart';

/// Primera pantalla: matrícula i connexió amb l'ordinador del taller.
class PantallaInici extends StatefulWidget {
  const PantallaInici({super.key, required this.serveis});

  final Serveis serveis;

  @override
  State<PantallaInici> createState() => _PantallaIniciState();
}

class _PantallaIniciState extends State<PantallaInici> {
  final _matricula = TextEditingController();
  bool? _connectat;
  List<Vehicle> _recents = const [];
  bool _ocupat = false;
  String? _error;

  ClientTaller get _taller => widget.serveis.taller;

  @override
  void initState() {
    super.initState();
    _refresca();
  }

  @override
  void dispose() {
    _matricula.dispose();
    super.dispose();
  }

  Future<void> _refresca() async {
    final connectat = await _taller.salut();
    var recents = const <Vehicle>[];
    if (connectat) {
      try {
        recents = await _taller.vehicles();
      } on ErrorTaller {
        // La llista és una ajuda: si falla, es pot començar igualment.
      }
    }
    if (!mounted) return;
    setState(() {
      _connectat = connectat;
      _recents = recents;
    });
  }

  /// Si la matrícula ja hi és (un altre mòbil l'ha començada), s'hi afegeix.
  Future<void> _comenca() async {
    final matricula = normalitzaMatricula(_matricula.text);
    if (matricula.isEmpty) return;
    if (!matriculaEspanyola(matricula)) {
      setState(() => _error = errorMatricula);
      return;
    }
    setState(() {
      _ocupat = true;
      _error = null;
    });
    try {
      final existents = await _taller.vehicles(matricula: matricula);
      final vehicle = existents.isNotEmpty
          ? existents.first
          : await _taller.desaVehicle(Vehicle.nou(matricula));
      if (!mounted) return;
      _matricula.clear();
      await _obre(vehicle);
    } on ErrorTaller catch (e) {
      if (mounted) setState(() => _error = e.missatge);
    } finally {
      if (mounted) setState(() => _ocupat = false);
    }
  }

  Future<void> _obre(Vehicle vehicle) async {
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) =>
            PantallaVehicle(serveis: widget.serveis, vehicle: vehicle),
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );
    await _refresca();
  }

  Future<void> _canviaServidor() async {
    final configuracio = widget.serveis.configuracio;
    final camp = TextEditingController(text: configuracio.urlServidor);
    final url = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ordinador del taller'),
        content: TextField(
          controller: camp,
          keyboardType: TextInputType.url,
          autofocus: true,
          decoration: const InputDecoration(
            helperText: "L'adreça que mostra «rodi serveix»",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL·LA'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, camp.text),
            child: const Text('DESA'),
          ),
        ],
      ),
    );
    camp.dispose();
    if (url == null || url.trim().isEmpty) return;
    await configuracio.canviaUrlServidor(url);
    await _refresca();
  }

  @override
  Widget build(BuildContext context) {
    final buida = normalitzaMatricula(_matricula.text).isEmpty;
    return Scaffold(
      appBar: const BarraRodi(),
      body: RefreshIndicator(
        color: ColorsRodi.tinta,
        onRefresh: _refresca,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              '${salutacio(DateTime.now())}!',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
            const Text(
              'Escriviu la matrícula per començar la revisió.',
              style: TextStyle(color: ColorsRodi.secundari),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _matricula,
                      inputFormatters: const [_FormatMatricula()],
                      textCapitalization: TextCapitalization.characters,
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                      decoration: const InputDecoration(labelText: 'Matrícula'),
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _comenca(),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        disabledBackgroundColor: ColorsRodi.linia,
                        disabledForegroundColor: ColorsRodi.secundari,
                      ),
                      onPressed: _ocupat || buida ? null : _comenca,
                      icon: const Icon(Icons.arrow_forward),
                      iconAlignment: IconAlignment.end,
                      label: Text(_ocupat ? 'UN MOMENT…' : 'OBRIR LA REVISIÓ'),
                    ),
                    if (buida) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Escriviu la matrícula',
                        style: TextStyle(color: ColorsRodi.secundari),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 12),
              Text(error, style: TextStyle(color: aspecte(Estat.illegal).text)),
            ],
            const SizedBox(height: 10),
            if (_taller.local)
              const Text(
                'Les dades es queden en aquest mòbil.',
                style: TextStyle(color: ColorsRodi.secundari),
              )
            else
              _EstatServidor(
                url: widget.serveis.configuracio.urlServidor,
                connectat: _connectat,
                onTap: _canviaServidor,
              ),
            if (_recents.isNotEmpty) ...[
              const SizedBox(height: 24),
              const Text(
                'VEHICLES RECENTS',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
              for (final v in _recents)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: _FilaRecent(v, onTap: () => _obre(v)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilaRecent extends StatelessWidget {
  const _FilaRecent(this.vehicle, {required this.onTap});

  final Vehicle vehicle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fetes = Posicio.values
        .where((p) => rodaFeta(vehicle.pneumatics[p]))
        .length;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const CircleAvatar(
          radius: 22,
          backgroundColor: ColorsRodi.groc,
          foregroundColor: ColorsRodi.tinta,
          child: Icon(Icons.directions_car),
        ),
        title: Text(
          formataMatricula(vehicle.matricula),
          style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1),
        ),
        subtitle: Text('$fetes de 4 rodes'),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _EstatServidor extends StatelessWidget {
  const _EstatServidor({
    required this.url,
    required this.connectat,
    required this.onTap,
  });

  final String url;
  final bool? connectat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (estat, text) = switch (connectat) {
      null => (Estat.senseDades, 'Comprovant…'),
      true => (Estat.correcte, 'Connectat'),
      false => (Estat.illegal, 'Sense connexió'),
    };
    final a = aspecte(estat);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(a.icona, color: a.text),
        title: Text(text),
        subtitle: Text(url),
        trailing: const Icon(Icons.edit),
        onTap: onTap,
      ),
    );
  }
}

/// Posa els espais de la matrícula a mesura que s'escriu.
class _FormatMatricula extends TextInputFormatter {
  const _FormatMatricula();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue nou,
  ) {
    final tall = nou.selection.baseOffset.clamp(0, nou.text.length);
    final crusAbans = nou.text
        .substring(0, tall)
        .replaceAll(RegExp(r'[^A-Za-z0-9]'), '')
        .length;
    final text = formataMatricula(nou.text);
    var vist = 0;
    var cursor = crusAbans == 0 ? 0 : text.length;
    if (crusAbans > 0) {
      for (var i = 0; i < text.length; i++) {
        if (RegExp(r'[A-Z0-9]').hasMatch(text[i])) vist++;
        if (vist >= crusAbans) {
          cursor = i + 1;
          break;
        }
      }
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor.clamp(0, text.length)),
    );
  }
}
