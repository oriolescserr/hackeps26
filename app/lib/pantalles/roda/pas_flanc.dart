// Les peces del primer pas de la roda: el que s'ha llegit del flanc.
part of 'pantalla_roda.dart';

/// Una fila del flanc: el nom, la casella on es llegeix i s'escriu, i què vol dir.
class _FilaFlanc extends StatelessWidget {
  const _FilaFlanc({
    required this.camp,
    required this.text,
    required this.dades,
    required this.enabled,
    required this.onCanvia,
  });

  final CampFlanc camp;
  final TextEditingController text;
  final DadesFlanc? dades;
  final bool enabled;
  final void Function(String) onCanvia;

  String get _nom => switch (camp) {
    CampFlanc.amplada => 'Amplada',
    CampFlanc.perfil => 'Perfil',
    CampFlanc.construccio => 'Construcció',
    CampFlanc.llanta => 'Llanta',
    CampFlanc.carrega => 'Índex de càrrega',
    CampFlanc.velocitat => 'Velocitat màxima',
    CampFlanc.dot => 'Data (DOT)',
    CampFlanc.marca => 'Marca',
  };

  /// Les xifres o lletres que hi caben.
  int get _llargada => switch (camp) {
    CampFlanc.amplada || CampFlanc.carrega => 3,
    CampFlanc.perfil || CampFlanc.construccio || CampFlanc.llanta => 2,
    CampFlanc.velocitat => 1,
    CampFlanc.dot => 4,
    CampFlanc.marca => 30,
  };

  bool get _numeric => const [
    CampFlanc.amplada,
    CampFlanc.perfil,
    CampFlanc.llanta,
    CampFlanc.carrega,
    CampFlanc.dot,
  ].contains(camp);

  /// Què vol dir el que hi ha escrit; null si no és un valor possible.
  String? _significat(String v) {
    final n = int.tryParse(v);
    return switch (camp) {
      CampFlanc.amplada => n != null && midaValida(n, 55, 16) ? 'mm' : null,
      CampFlanc.perfil =>
        n != null && midaValida(205, n, 16) ? "% de l'amplada" : null,
      CampFlanc.construccio => switch (v.toUpperCase()) {
        'R' || 'ZR' => 'radial',
        _ => null,
      },
      CampFlanc.llanta =>
        n != null && midaValida(205, 55, n) ? 'polzades' : null,
      CampFlanc.carrega => switch (Taules.indexCarregaKg[n]) {
        final kg? => '$kg kg',
        null => null,
      },
      CampFlanc.velocitat => switch (Taules.indexVelocitatKmh[v
          .toUpperCase()]) {
        final kmh? => '$kmh km/h',
        null => null,
      },
      CampFlanc.dot => switch (dades?.dot) {
        final d? => '${d.edatAnys} ${d.edatAnys == 1 ? 'any' : 'anys'}',
        null => null,
      },
      CampFlanc.marca => '',
    };
  }

  @override
  Widget build(BuildContext context) {
    final valor = text.text.trim();
    final significat = valor.isEmpty ? '' : _significat(valor);
    final marca = camp == CampFlanc.marca;
    // Mentre s'escriu no es renya: l'error surt amb la casella plena.
    // La construcció pot ser d'una lletra: només la Z encara espera la R.
    final erroni =
        significat == null &&
        (valor.length >= _llargada ||
            (camp == CampFlanc.construccio && valor.toUpperCase() != 'Z'));
    OutlineInputBorder vora(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: BorderSide(color: color, width: 1.5),
    );
    final casella = TextField(
      key: ValueKey(camp),
      controller: text,
      enabled: enabled,
      onChanged: onCanvia,
      keyboardType: _numeric ? TextInputType.number : TextInputType.text,
      textCapitalization: marca
          ? TextCapitalization.words
          : TextCapitalization.characters,
      textInputAction: marca ? TextInputAction.done : TextInputAction.next,
      inputFormatters: [
        LengthLimitingTextInputFormatter(_llargada),
        if (_numeric) FilteringTextInputFormatter.digitsOnly,
      ],
      style: const TextStyle(
        fontFamily: fontSistema,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
      decoration: InputDecoration(
        isDense: true,
        fillColor: ColorsRodi.fons,
        // L'error de format i el significat van dins la casella, a la dreta.
        // Easter egg
        suffixText: switch (erroni ? 'No vàlid' : significat) {
          final text? => textEgg(context, text),
          null => null,
        },
        suffixStyle: TextStyle(
          fontFamily: fontSistema,
          color: erroni ? aspecte(Estat.illegal).text : ColorsRodi.secundari,
          fontSize: 13,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
        enabledBorder: vora(
          erroni ? aspecte(Estat.illegal).text : ColorsRodi.linia,
        ),
        disabledBorder: vora(ColorsRodi.linia),
        focusedBorder: vora(ColorsRodi.tinta),
      ),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Row(
        children: [
          SizedBox(
            width: 136,
            child: Text(
              _nom,
              style: const TextStyle(
                fontFamily: fontSistema,
                color: ColorsRodi.secundari,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          // Totes les caselles omplen la resta de la fila: fan el mateix.
          Expanded(child: casella),
        ],
      ),
    );
  }
}

/// Una sola línia per a tota la lectura, als dos passos: mentre dura no bloqueja
/// res, i quan s'ha llegit tot, ho diu.
class _EstatLectura extends StatelessWidget {
  const _EstatLectura(this.c);
  final ControladorRoda c;

  @override
  Widget build(BuildContext context) {
    final d = c.dades;
    final complet =
        d?.mida != null &&
        d?.carrega != null &&
        d?.velocitat != null &&
        d?.dot != null;
    if (!c.llegint && !complet) return const SizedBox.shrink();
    final (icona, color, text) = c.llegint
        ? (
            Icons.document_scanner,
            ColorsRodi.tinta,
            'Llegint el flanc. Podeu continuar.',
          )
        : (
            Icons.check_circle,
            aspecte(Estat.correcte).text,
            'Flanc llegit. Reviseu les dades.',
          );
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 8,
            children: [
              Icon(icona, size: 20, color: color),
              Expanded(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: fontSistema,
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          if (c.llegint) ...[
            const SizedBox(height: 6),
            RodaRodant(avanc: c.avanc),
          ],
        ],
      ),
    );
  }
}

/// Les fotos fetes, amb quants camps ha trobat cadascuna i el text que n'ha llegit.
class _FotosFlanc extends StatelessWidget {
  const _FotosFlanc({
    required this.fotos,
    required this.llegint,
    required this.onTreu,
  });
  final List<FotoFlanc> fotos;
  final bool llegint;
  final void Function(int)? onTreu;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (i, foto) in fotos.indexed)
          ExpansionTile(
            leading: FotoAmpliable(
              foto.cami,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.file(
                  File(foto.cami),
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                  cacheWidth: 200,
                ),
              ),
            ),
            title: Text(
              foto.dades.isEmpty
                  ? 'Foto ${i + 1}'
                  : 'Foto ${i + 1} (${foto.dades})',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: estilSistema,
            ),
            subtitle: Text(
              foto.text.isEmpty
                  ? (llegint ? 'Llegint…' : 'Cap text llegit')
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
              FotoAmpliable(
                foto.cami,
                child: Image.file(File(foto.cami), cacheWidth: 1200),
              ),
              const SizedBox(height: 8),
              SelectableText(
                // Easter egg
                textEgg(context, foto.text.isEmpty ? '(cap text)' : foto.text),
                style: estilSistema,
              ),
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
            style: const TextStyle(
              fontFamily: fontSistema,
              fontWeight: FontWeight.w600,
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, mida) in mides.indexed)
                ChoiceChip(
                  label: Text(
                    mida,
                    style: const TextStyle(
                      fontFamily: fontSistema,
                      fontSize: 16,
                    ),
                  ),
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
