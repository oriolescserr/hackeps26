import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../contracte/model.dart';
import '../../contracte/taules.dart';
import '../../dades/taller.dart';
import '../../flanc/consens.dart';
import '../../flanc/dubtes.dart';
import '../../flanc/lector_text.dart';
import '../../flanc/preparador_imatge.dart';
import '../../flanc/regles.dart';
import 'foto_flanc.dart';
import 'lectura_flanc.dart';

/// Les caselles del flanc, en l'ordre de la pantalla.
enum CampFlanc {
  amplada,
  perfil,
  construccio,
  llanta,
  carrega,
  velocitat,
  dot,
  marca,
}

/// El que hi ha d'escrit a cada casella per a unes dades.
Map<CampFlanc, String> _caselles(DadesFlanc? d) => {
  CampFlanc.amplada: '${d?.mida?.amplada ?? ''}',
  CampFlanc.perfil: '${d?.mida?.perfil ?? ''}',
  CampFlanc.construccio: d?.mida?.construccio ?? '',
  CampFlanc.llanta: '${d?.mida?.llanta ?? ''}',
  CampFlanc.carrega: '${d?.carrega?.index ?? ''}',
  CampFlanc.velocitat: d?.velocitat?.codi ?? '',
  CampFlanc.dot: d?.dot?.codi ?? '',
  CampFlanc.marca: d?.marca ?? '',
};

/// La lògica d'una roda, separada de la pantalla perquè es pugui provar sense
/// càmera ni xarxa (test/controlador_roda_test.dart).
class ControladorRoda extends ChangeNotifier {
  ControladorRoda({
    required this.lector,
    required this.taller,
    required this.vehicleId,
    required this.posicio,
    this.preparador = const SenseVariants(),
    Pneumatic? inicial,
  }) : _dades = inicial?.flanc,
       _textOcr = inicial?.textOcr,
       _camps = _caselles(inicial?.flanc),
       _origenFlanc = inicial?.origen.flanc,
       _profunditat = inicial?.profunditatMm ?? const Profunditat(),
       _origenProfunditat = inicial?.origen.profunditat;

  final LectorText lector;
  final PreparadorImatge preparador;
  final Taller taller;
  final String vehicleId;
  final Posicio posicio;

  DadesFlanc? _dades;
  String? _textOcr;
  Map<CampFlanc, String> _camps;

  /// Les caselles escrites a mà: una foto nova no les trepitja.
  final _aMa = <CampFlanc>{};
  Origen? _origenFlanc;
  Profunditat _profunditat;
  Origen? _origenProfunditat;
  bool _ocupat = false;
  final _fotos = <FotoFlanc>[];

  /// Les lectures de les fotos acceptades.
  final _lectures = <LecturaFlanc>[];

  /// Les caselles plenes que ja s'han donat per bones: una lectura que acabi més
  /// tard només n'omple les buides.
  final _confirmades = <CampFlanc>{};

  /// El recepcionista ha escrit o triat la mida: no se'n tria cap de sola.
  bool _midaAMa = false;
  bool _tancat = false;
  String? _error;

  DadesFlanc? get dades => _dades;

  /// El que hi ha escrit en una casella, encara que no sigui vàlid.
  String camp(CampFlanc c) => _camps[c]!;
  Origen? get origenFlanc => _origenFlanc;
  Profunditat get profunditat => _profunditat;
  bool get ocupat => _ocupat;
  String? get error => _error;

  /// Hi ha alguna foto acceptada que encara es llegeix. No bloqueja res.
  bool get llegint => _lectures.any((l) => l.llegint);

  /// De 0 a 1, quantes versions se n'han llegit.
  double get avanc {
    var (fets, total) = (0, 0);
    for (final l in _lectures.where((l) => l.llegint)) {
      fets += l.fets;
      total += l.total;
    }
    return total == 0 ? 0 : fets / total;
  }

  List<FotoFlanc> get fotos => List.unmodifiable(_fotos);

  /// Prepara la lectura d'una foto. No canvia cap casella fins a [accepta].
  LecturaFlanc novaFoto(String cami) => LecturaFlanc(cami);

  /// Comença a llegir tota la foto en segon pla, si no havia començat.
  Future<void> llegeixFoto(LecturaFlanc lectura) => lectura.inici ??= _llegeix(
    lectura,
    () => _versions(
      lectura,
      [lectura.cami],
      preparador.variants(lectura.cami),
      (textos) => lectura.foto = textos,
    ),
    error:
        "No s'ha pogut llegir la foto. Torneu-la a fer o escriviu les dades.",
  );

  /// Llegeix una línia repassada amb el dit, en segon pla: se'n poden llegir unes
  /// quantes alhora.
  Future<void> llegeixLinia(
    LecturaFlanc lectura,
    Future<List<String>> redrecada,
  ) async {
    final index = lectura.linies.length;
    lectura.linies.add(const []);
    lectura.liniesPendents++;
    await _llegeix(lectura, () async {
      try {
        final franges = await redrecada;
        await _versions(
          lectura,
          franges,
          Future.wait(franges.map(preparador.variantsFranja))
              .then((v) => [for (final versions in v) ...versions]),
          (textos) => lectura.linies[index] = textos,
        );
      } finally {
        lectura.liniesPendents--;
      }
    }, error: "No s'ha pogut llegir. Torneu-ho a provar.");
  }

  /// Les que fa `PreparadorImatgeReal` de cada foto i de cada franja.
  static const _versionsHabituals = 6;

  /// Llegeix `directes` mentre es preparen les altres versions, perquè la primera
  /// resposta no s'hagi d'esperar. `posa` rep el que hi ha llegit fins ara, en l'ordre
  /// de les versions al final.
  Future<void> _versions(
    LecturaFlanc lectura,
    List<String> directes,
    Future<List<String>> totes,
    void Function(List<String>) posa,
  ) async {
    totes.ignore(); // l'error surt a l'await de sota
    final textos = <String, String>{};
    Future<void> llegeix(Iterable<String> camins) async {
      for (final cami in camins) {
        if (lectura.descartada || textos.containsKey(cami)) continue;
        final text = await lector.llegeix(cami);
        debugPrint('OCR $cami: $text');
        textos[cami] = text;
        _canvia(() => lectura.fets++);
        // Les caselles d'una foto acceptada no ballen: s'omplen en acabar cada part.
        if (!lectura.acceptada) _canvia(() => posa([...textos.values]));
      }
    }

    // Mentre no se sap quantes versions hi haurà, es compten les habituals.
    final esperades = directes.length * _versionsHabituals;
    lectura.total += esperades;
    await llegeix(directes);
    final versions = await totes;
    lectura.total += versions.length - esperades;
    await llegeix(versions);
    posa([for (final v in versions) ?textos[v]]);
  }

  Future<void> _llegeix(
    LecturaFlanc lectura,
    Future<void> Function() tasca, {
    required String error,
  }) {
    Future<void> executa() async {
      try {
        await tasca();
      } on Exception catch (e) {
        debugPrint(
          'Error llegint el flanc: $e',
        ); // el detall, només al registre
        if (!lectura.descartada) {
          lectura.error = error;
          if (lectura.acceptada) _error = error;
        }
      } finally {
        lectura.pendents--;
        if (lectura.acceptada && !lectura.descartada) {
          _publica(lectura);
        } else {
          _canvia(() {});
        }
      }
    }

    lectura.pendents++;
    lectura.error = null;
    final futur = executa();
    lectura.tasques.add(futur);
    _canvia(() {});
    return futur;
  }

  /// El que s'ha llegit passa a les caselles, i el que encara es llegeix hi anirà
  /// arribant. La foto i les seves línies són un sol vot.
  Future<void> accepta(LecturaFlanc lectura) async {
    lectura.acceptada = true;
    _error = null;
    _confirmades.clear();
    _lectures.add(lectura);
    unawaited(llegeixFoto(lectura));
    _publica(lectura);
    await Future.wait(lectura.tasques);
  }

  /// S'ha sortit sense acceptar: el que es llegia es deixa córrer.
  void descarta(LecturaFlanc lectura) => lectura.descartada = true;

  /// El flanc es dona per bo tal com es veu: el que ja és ple no canviarà sol.
  void confirmaFlanc() =>
      _confirmades.addAll(CampFlanc.values.where((c) => camp(c).isNotEmpty));

  void _publica(LecturaFlanc lectura) {
    _posaFoto(
      lectura.cami,
      lectura.textos,
      lectura.linies.where((l) => l.isNotEmpty).length,
    );
    // Sense res llegit encara, no es buida el que hi havia.
    if (!lectura.llegint || lectura.textos.isNotEmpty) {
      _recombina();
    } else {
      _canvia(() {});
    }
    if (!lectura.llegint) _triaHabitual();
  }

  void _posaFoto(String cami, List<String> textos, int linies) {
    final lectures = [for (final t in textos) llegeixText(t)];
    var millor = '';
    var millorPunts = -1;
    for (final (i, text) in textos.indexed) {
      final punts = puntuacio(lectures[i]);
      if (punts > millorPunts || (millor.isEmpty && text.trim().isNotEmpty)) {
        millorPunts = punts;
        millor = text.trim();
      }
    }
    final foto = FotoFlanc(
      cami: cami,
      lectures: lectures,
      text: millor,
      textos: [...textos],
      linies: linies,
    );
    final index = _fotos.indexWhere((f) => f.cami == cami);
    index < 0 ? _fotos.add(foto) : _fotos[index] = foto;
  }

  void treuFoto(int index) {
    final foto = _fotos.removeAt(index);
    _lectures.removeWhere((l) {
      if (l.cami == foto.cami) descarta(l);
      return l.descartada;
    });
    _confirmades.clear();
    _recombina();
  }

  void _recombina() => _canvia(() {
    final abans = _alternativesMida;
    _alternativesMida = const [];
    if (_fotos.isEmpty) return;
    final combinada = combina([for (final f in _fotos) f.lectures]);
    final textos = [for (final f in _fotos) f.text].where((t) => t.isNotEmpty);
    _textOcr = textos.join('\n---\n');
    final llegides = _caselles(combinada);
    _camps = {
      for (final c in CampFlanc.values)
        c: _conserva(c) ? _camps[c]! : llegides[c]!,
    };
    _dades = _interpreta(combinada.extres);
    _origenFlanc = _aMa.isEmpty ? Origen.ocr : Origen.corregit;
    // Si el recepcionista ja ha triat, les opcions es queden com les ha vist.
    _alternativesMida = _midaAMa && abans.contains(_dades?.mida?.toString())
        ? abans
        : _midesDubtoses(
            _campsMida.every(_conserva) ? _dades?.mida : combinada.mida,
          );
  });

  static const _campsMida = [
    CampFlanc.amplada,
    CampFlanc.perfil,
    CampFlanc.construccio,
    CampFlanc.llanta,
  ];

  /// Una lectura nova no toca aquesta casella.
  bool _conserva(CampFlanc c) => _aMa.contains(c) || _confirmades.contains(c);

  /// Les mides possibles si alguna lletra llegida pot ser més d'una xifra, la més
  /// probable primer. Triar-ne una no canvia l'ordre. Buida si no hi ha dubte.
  List<String> get alternativesMida => _alternativesMida;
  List<String> _alternativesMida = const [];

  List<String> _midesDubtoses(Mida? actual) {
    if (actual == null) {
      // Sense mida sencera: proposem les que casen amb l'amplada i el perfil.
      return midesPerAmpladaIPerfil([
        for (final foto in _fotos) ...foto.textos,
      ]);
    }
    final possibles = midesPossibles([
      for (final foto in _fotos) ...foto.textos,
    ]);
    if (possibles.length < 2 || !possibles.contains(actual.toString())) {
      return const [];
    }
    // Les mides habituals al mercat espanyol, primer.
    final ordenades = possibles.toList()
      ..sort((a, b) => (_habitual(b) ? 1 : 0) - (_habitual(a) ? 1 : 0));
    return [
      actual.toString(),
      ...ordenades.where((m) => m != actual.toString()),
    ];
  }

  static bool _habitual(String mida) => Taules.midesHabituals.contains(mida);

  /// Si només una de les mides possibles és habitual, es tria sola (el
  /// recepcionista la pot canviar igualment).
  void _triaHabitual() {
    // Si la llanta no s'ha llegit, no es tria res per ell.
    if (_dades?.mida == null || _midaAMa) return;
    if (_campsMida.any(_confirmades.contains)) return;
    final habituals = _alternativesMida.where(_habitual).toList();
    if (habituals.length == 1 && habituals.single != _alternativesMida.first) {
      final mida = habituals.single;
      _posaMida(mida);
      _canvia(
        () => _alternativesMida = [
          mida,
          ..._alternativesMida.where((m) => m != mida),
        ],
      );
    }
  }

  /// El recepcionista tria la mida bona entre les possibles.
  void triaMida(String mida) {
    _midaAMa = true;
    _posaMida(mida);
  }

  void _posaMida(String mida) {
    if (_dades?.mida?.toString() == mida) return;
    final triada = _caselles(llegeixText(mida));
    _canvia(() {
      for (final c in _campsMida) {
        _camps[c] = triada[c]!;
        _aMa.add(c);
      }
      _desaCaselles();
    });
  }

  /// El recepcionista escriu una casella, amb foto o sense.
  void canviaCamp(CampFlanc camp, String text) => _canvia(() {
    _camps[camp] = text.trim();
    _aMa.add(camp);
    if (_campsMida.contains(camp)) _midaAMa = true;
    _desaCaselles();
  });

  void _desaCaselles() {
    final dades = _interpreta(_dades?.extres ?? const []);
    final buides = _camps.values.every((v) => v.isEmpty);
    _dades = buides && dades.extres.isEmpty ? null : dades;
    _origenFlanc = _dades == null
        ? null
        : (_textOcr == null ? Origen.manual : Origen.corregit);
  }

  /// De les caselles a les dades. El que és incomplet o impossible queda a null;
  /// la mida només hi és si les quatre caselles ho són.
  DadesFlanc _interpreta(List<String> extres) {
    final amplada = int.tryParse(camp(CampFlanc.amplada));
    final perfil = int.tryParse(camp(CampFlanc.perfil));
    final llanta = int.tryParse(camp(CampFlanc.llanta));
    final construccio = camp(CampFlanc.construccio).toUpperCase();
    final mida =
        amplada != null &&
            perfil != null &&
            llanta != null &&
            const ['R', 'ZR'].contains(construccio) &&
            midaValida(amplada, perfil, llanta)
        ? Mida(
            amplada: amplada,
            perfil: perfil,
            construccio: construccio,
            llanta: llanta,
          )
        : null;
    final index = int.tryParse(camp(CampFlanc.carrega));
    final kg = Taules.indexCarregaKg[index];
    final codi = camp(CampFlanc.velocitat).toUpperCase();
    final kmh = Taules.indexVelocitatKmh[codi];
    final data = camp(CampFlanc.dot);
    final dot = data.length == 4 ? llegeixText('DOT $data').dot : null;
    final marca = camp(CampFlanc.marca);
    return DadesFlanc(
      marca: marca.isEmpty ? null : marca,
      mida: mida,
      carrega: kg == null ? null : Carrega(index: index!, kg: kg),
      velocitat: kmh == null ? null : Velocitat(codi: codi, kmh: kmh),
      dot: dot,
      extres: extres,
      avisos: [
        if (mida == null) "No s'ha trobat la mida (com 205/55 R16).",
        if (dot == null) "No s'ha trobat la data de fabricació (DOT).",
      ],
    );
  }

  /// Zones mesurades amb la foto de la moneda (la resta, a mà).
  final _zonesFoto = <Zona>{};

  /// Accepta "4,8" i "4.8". Torna false si el valor no és vàlid.
  bool canviaProfunditat(Zona zona, String text, {bool desDeFoto = false}) {
    final net = text.trim().replaceAll(',', '.');
    final valor = net.isEmpty ? null : double.tryParse(net);
    if (net.isNotEmpty && (valor == null || valor < 0 || valor > 20)) {
      return false;
    }
    final p = _profunditat;
    _canvia(() {
      _profunditat = Profunditat(
        interior: zona == Zona.interior ? valor : p.interior,
        centre: zona == Zona.centre ? valor : p.centre,
        exterior: zona == Zona.exterior ? valor : p.exterior,
      );
      desDeFoto ? _zonesFoto.add(zona) : _zonesFoto.remove(zona);
      final ambValor = Zona.values.where((z) => _profunditat.de(z) != null);
      _origenProfunditat = ambValor.isEmpty
          ? null
          : ambValor.every(_zonesFoto.contains)
          ? Origen.foto
          : Origen.manual;
    });
    return true;
  }

  Pneumatic get pneumatic => Pneumatic(
    flanc: _dades,
    textOcr: _textOcr,
    profunditatMm: _profunditat.buida ? null : _profunditat,
    origen: Origens(flanc: _origenFlanc, profunditat: _origenProfunditat),
  );

  Future<bool> desa() async {
    _canvia(() {
      _ocupat = true;
      _error = null;
    });
    try {
      // El que ja es veu no canvia; el que falta encara pot arribar.
      confirmaFlanc();
      await Future.wait(_lectures.expand((l) => l.tasques));
      await taller.desaPneumatic(vehicleId, posicio, pneumatic);
      return true;
    } on ErrorTaller catch (e) {
      _canvia(() => _error = e.missatge);
      return false;
    } finally {
      _canvia(() => _ocupat = false);
    }
  }

  void _canvia(void Function() canvi) {
    canvi();
    // Una lectura pot acabar quan ja s'ha sortit de la roda.
    if (!_tancat) notifyListeners();
  }

  @override
  void dispose() {
    _tancat = true;
    _lectures.forEach(descarta);
    super.dispose();
  }
}
