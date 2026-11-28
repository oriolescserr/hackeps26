// Les peces del primer pas de la roda: el que s'ha llegit del flanc.
part of 'pantalla_roda.dart';

/// Els camps interpretats. El que falta surt marcat perquè es vegi d'un cop d'ull.
class _ResumFlanc extends StatelessWidget {
  const _ResumFlanc(this.dades, {this.combinada});
  final DadesFlanc? dades;
  final LecturaCombinada? combinada;

  @override
  Widget build(BuildContext context) {
    final d = dades;
    final files = <(String, String?, String?)>[
      ('Mida', d?.mida?.toString(), 'mida'),
      (
        'Càrrega',
        switch (d?.carrega) {
          final c? => '${c.index} (${c.kg} kg)',
          null => null,
        },
        'carrega',
      ),
      (
        'Velocitat',
        switch (d?.velocitat) {
          final v? => '${v.codi} (${v.kmh} km/h)',
          null => null,
        },
        'velocitat',
      ),
      (
        'Fabricació',
        switch (d?.dot) {
          final dot? =>
            'Setmana ${dot.setmana} de ${dot.any} (${dot.edatAnys} ${dot.edatAnys == 1 ? 'any' : 'anys'})',
          null => null,
        },
        'dot',
      ),
      ('Marca', d?.marca, 'marca'),
      if (d != null && d.extres.isNotEmpty)
        ('Altres', d.extres.join(', '), null),
    ];
    final falta = aspecte(Estat.senseDades);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          spacing: 6,
          children: [
            for (final (nom, valor, camp) in files)
              Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(
                      nom,
                      style: const TextStyle(color: ColorsRodi.secundari),
                    ),
                  ),
                  Expanded(
                    child: valor == null
                        ? Row(
                            spacing: 4,
                            children: [
                              Icon(falta.icona, size: 16, color: falta.text),
                              Text(
                                'No llegit',
                                style: TextStyle(color: falta.text),
                              ),
                            ],
                          )
                        : Text(
                            valor,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                  if (combinada case final c?
                      when camp != null && valor != null)
                    _Vots(c.vots[camp] ?? 0, c.fotos),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Quantes fotos coincideixen en un camp. Verd si n'hi ha més d'una.
class _Vots extends StatelessWidget {
  const _Vots(this.vots, this.fotos);
  final int vots;
  final int fotos;

  @override
  Widget build(BuildContext context) {
    final a = aspecte(vots >= 2 ? Estat.correcte : Estat.planificar);
    return Tooltip(
      message: 'Fotos que coincideixen en aquest valor',
      child: Text(
        '$vots/$fotos',
        style: TextStyle(color: a.text, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Les fotos fetes, amb quants camps ha trobat cadascuna i el text que n'ha llegit.
class _FotosFlanc extends StatelessWidget {
  const _FotosFlanc({required this.fotos, required this.onTreu});
  final List<FotoFlanc> fotos;
  final void Function(int)? onTreu;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (i, foto) in fotos.indexed)
          ExpansionTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.file(
                File(foto.cami),
                width: 48,
                height: 48,
                fit: BoxFit.cover,
                cacheWidth: 200,
              ),
            ),
            title: Text(
              'Foto ${i + 1}: ${foto.campsTrobats} de $puntuacioMaxima camps'
              '${foto.franges > 0 ? ' · ${foto.franges} ${foto.franges == 1 ? 'línia' : 'línies'}' : ''}',
            ),
            subtitle: Text(
              foto.text.isEmpty
                  ? 'Cap text llegit'
                  : foto.text.replaceAll('\n', ' '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: IconButton(
              tooltip: 'Treure aquesta foto',
              onPressed: onTreu == null ? null : () => onTreu!(i),
              icon: const Icon(Icons.close),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Image.file(File(foto.cami), cacheWidth: 1200),
              const SizedBox(height: 8),
              SelectableText(foto.text.isEmpty ? '(cap text)' : foto.text),
            ],
          ),
      ],
    ),
  );
}

/// Quan una lletra pot ser més d'una xifra (la S pot ser 5 o 6), el recepcionista
/// mira el pneumàtic i toca la mida bona.
class _TriaMida extends StatelessWidget {
  const _TriaMida({
    required this.mides,
    required this.llegida,
    required this.onTria,
  });
  final List<String> mides;

  /// Fals si la llanta no s'ha llegit i cap opció està triada encara.
  final bool llegida;
  final void Function(String) onTria;

  @override
  Widget build(BuildContext context) => Card(
    color: const Color(0xFFFFF3A8),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            llegida
                ? 'Hi ha una xifra dubtosa a la mida. Mireu el pneumàtic: quina és?'
                : "La mida no s'ha llegit sencera. Toqueu la que hi ha al pneumàtic:",
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, mida) in mides.indexed)
                ChoiceChip(
                  label: Text(mida, style: const TextStyle(fontSize: 18)),
                  selected: llegida && i == 0,
                  onSelected: (_) => onTria(mida),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
