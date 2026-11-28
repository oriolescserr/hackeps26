import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../contracte/model.dart';
import '../../core/data.dart';
import '../../core/salutacio.dart';
import '../../core/tema.dart';
import '../../dades/taller.dart';
import '../../widgets/barra_rodi.dart';
import '../info/pantalla_info.dart';
import '../vehicle/pantalla_vehicle.dart';

/// Primera pantalla: matrícula i vehicles recents.
class PantallaInici extends StatefulWidget {
  const PantallaInici({super.key, required this.serveis});

  final Serveis serveis;

  @override
  State<PantallaInici> createState() => _PantallaIniciState();
}

class _PantallaIniciState extends State<PantallaInici> {
  final _matricula = TextEditingController();
  List<Vehicle> _recents = const [];
  bool _ocupat = false;
  String? _error;

  Taller get _taller => widget.serveis.taller;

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
    final recents = await _taller.vehicles();
    if (!mounted) return;
    setState(() => _recents = recents);
  }

  /// Si la matrícula ja hi és, es continua la mateixa revisió.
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
      MaterialPageRoute<void>(
        builder: (_) =>
            PantallaVehicle(serveis: widget.serveis, vehicle: vehicle),
      ),
    );
    await _refresca();
  }

  @override
  Widget build(BuildContext context) {
    final buida = normalitzaMatricula(_matricula.text).isEmpty;
    return Scaffold(
      appBar: BarraRodi(
        accions: [
          IconButton(
            tooltip: 'Informació',
            icon: const Icon(Icons.info_outline, size: 22),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const PantallaInfo()),
            ),
          ),
        ],
      ),
      body: ListView(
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
                    decoration: InputDecoration(
                      labelText: 'Matrícula',
                      // La vora vermella mentre hi ha l'error.
                      enabledBorder: _error == null ? null : _voraError,
                      focusedBorder: _error == null ? null : _voraError,
                    ),
                    // Tornar a escriure esborra l'error.
                    onChanged: (_) => setState(() => _error = null),
                    onSubmitted: (_) => _comenca(),
                  ),
                  if (_error case final error?) ...[
                    const SizedBox(height: 8),
                    _Error(error),
                  ],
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
    );
  }
}

final _voraError = OutlineInputBorder(
  borderRadius: BorderRadius.circular(8),
  borderSide: BorderSide(color: aspecte(Estat.illegal).text, width: 2),
);

/// Una línia curta sobre fons vermell suau, amb icona.
class _Error extends StatelessWidget {
  const _Error(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final a = aspecte(Estat.illegal);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: a.fons,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          spacing: 8,
          children: [
            Icon(Icons.error_outline, size: 20, color: a.text),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: a.text, fontWeight: FontWeight.w700),
              ),
            ),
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
    final creat = DateTime.tryParse(vehicle.creat ?? '');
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
        subtitle: creat == null ? null : Text(dataBonica(creat)),
        trailing: const Icon(Icons.chevron_right),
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
