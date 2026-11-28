import 'package:flutter/material.dart';

import '../app.dart';
import '../contracte/model.dart';
import '../core/tema.dart';
import '../dades/client_taller.dart';
import 'vehicle.dart';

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
      MaterialPageRoute<void>(
        builder: (_) =>
            PantallaVehicle(serveis: widget.serveis, vehicle: vehicle),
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
    return Scaffold(
      appBar: AppBar(title: const Text('RODI VISION')),
      body: RefreshIndicator(
        onRefresh: _refresca,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _EstatServidor(
              url: widget.serveis.configuracio.urlServidor,
              connectat: _connectat,
              onTap: _canviaServidor,
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _matricula,
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
              decoration: const InputDecoration(labelText: 'Matrícula'),
              onSubmitted: (_) => _comenca(),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _ocupat ? null : _comenca,
              child: Text(_ocupat ? 'UN MOMENT…' : 'COMENÇAR'),
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 12),
              Text(error, style: TextStyle(color: aspecte(Estat.illegal).text)),
            ],
            if (_recents.isNotEmpty) ...[
              const SizedBox(height: 32),
              const Text(
                'VEHICLES RECENTS',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
              for (final v in _recents)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    v.matricula,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('${v.pneumatics.length} de 4 rodes'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _obre(v),
                ),
            ],
          ],
        ),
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
