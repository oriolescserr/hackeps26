const _mesos = [
  'de gener',
  'de febrer',
  'de març',
  "d'abril",
  'de maig',
  'de juny',
  'de juliol',
  "d'agost",
  'de setembre',
  "d'octubre",
  'de novembre',
  'de desembre',
];

/// «28 de novembre de 2026», en l'hora del mòbil.
String dataBonica(DateTime data) {
  final local = data.toLocal();
  return '${local.day} ${_mesos[local.month - 1]} de ${local.year}';
}
