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
  String? _progres;
  final _fotos = <FotoFlanc>[];
  LecturaCombinada? _combinada;
  String? _avis;
  String? _error;

  DadesFlanc? get dades => _dades;

  /// El que hi ha escrit en una casella, encara que no sigui vàlid.
  String camp(CampFlanc c) => _camps[c]!;
  Origen? get origenFlanc => _origenFlanc;
  Profunditat get profunditat => _profunditat;
  bool get ocupat => _ocupat;
  String? get error => _error;

  /// Què s'està fent ara mateix ("Llegint la foto 2: versió 3 de 6").
  String? get progres => _progres;

  /// Explica una lectura pobra (sense text o sense dades).
  String? get avis => _avis;
  String? get textOcr => _textOcr;
  List<FotoFlanc> get fotos => List.unmodifiable(_fotos);

  /// Quantes fotos coincideixen en cada camp (null si no hi ha fotos).
  LecturaCombinada? get combinada => _combinada;

  /// Llegeix una foto (les línies redreçades i, si `sencera`, les versions de tota la
  /// foto) i torna a votar amb totes. Si la foto ja hi era, s'hi afegeix el que s'ha
  /// llegit: la foto i les seves línies són un sol vot.
  Future<void> afegeixFoto(
    String camiImatge, {
    List<String> franges = const [],
    bool sencera = true,
  }) async {
    final index = _fotos.indexWhere((f) => f.cami == camiImatge);
    final abans = index < 0 ? null : _fotos[index];
    final numero = (index < 0 ? _fotos.length : index) + 1;
    _canvia(() {
      _ocupat = true;
      _error = null;
      _progres = 'Preparant la foto $numero…';
    });
    try {
      final versions = [
        // Alhora, cada una al seu fil: és el que més triga.
        for (final v in await Future.wait(
          franges.map(preparador.variantsFranja),
        ))
          ...v,
        if (sencera) ...await preparador.variants(camiImatge),
      ];
      final lectures = <DadesFlanc>[];
      final textos = <String>[];
      var millorText = abans?.text ?? '';
      var millorPunts = abans?.campsTrobats ?? -1;
      for (final (i, versio) in versions.indexed) {
        _canvia(
          () => _progres =
              'Llegint la foto $numero: versió ${i + 1} de ${versions.length}',
        );
        final text = await lector.llegeix(versio);
        final dades = llegeixText(text);
        debugPrint(
          'OCR foto $numero versió ${i + 1} (${puntuacio(dades)} camps): $text',
        );
        lectures.add(dades);
        textos.add(text);
        if (puntuacio(dades) > millorPunts ||
            (millorText.isEmpty && text.trim().isNotEmpty)) {
          millorPunts = puntuacio(dades);
          millorText = text.trim();
        }
      }
      final foto = FotoFlanc(
        cami: camiImatge,
        lectures: [...?abans?.lectures, ...lectures],
        text: millorText,
        textos: [...?abans?.textos, ...textos],
        linies: (abans?.linies ?? 0) + (franges.isEmpty ? 0 : 1),
      );
      if (abans == null) {
        _fotos.add(foto);
      } else {
        _fotos[index] = foto;
      }
      _recombina();
      // Amb una línia sola encara en poden venir més: no es tria res per ell.
      if (sencera) _triaHabitual();
    } on Exception catch (e) {
      debugPrint('Error llegint la foto: $e'); // el detall, només al registre
      _canvia(
        () => _error = "No s'ha pogut llegir la foto. Torneu-la a fer o escriviu les dades.",
      );
    } finally {
      _canvia(() {
        _ocupat = false;
        _progres = null;
      });
    }
  }

  void treuFoto(int index) {
    _fotos.removeAt(index);
    _recombina();
  }

  void _recombina() => _canvia(() {
    _avis = null;
    _alternativesMida = const [];
    if (_fotos.isEmpty) {
      _combinada = null;
      return;
    }
    final combinada = combina([for (final f in _fotos) f.lectures]);
    final textos = [for (final f in _fotos) f.text].where((t) => t.isNotEmpty);
    _combinada = combinada;
    _textOcr = textos.join('\n---\n');
    final llegides = _caselles(combinada.dades);
    _camps = {
      for (final c in CampFlanc.values)
        c: _aMa.contains(c) ? _camps[c]! : llegides[c]!,
    };
    _dades = _interpreta(combinada.dades.extres);
    _origenFlanc = _aMa.isEmpty ? Origen.ocr : Origen.corregit;
    final trobats = combinada.vots.length;
    if (textos.isEmpty) {
      _avis =
          "No s'ha trobat cap text. Acosteu-vos, enfoqueu les lletres i il·lumineu "
          'de costat (una llanterna rasant, no el flaix).';
    } else if (trobats == 0) {
      _avis =
          "S'ha llegit text però cap dada del pneumàtic. Afegiu una foto més a prop "
          'de la mida (205/55 R16...) o escriviu les dades a les caselles.';
    } else if (combinada.dades.mida == null || combinada.dades.dot == null) {
      _avis =
          'Falta ${combinada.dades.mida == null ? 'la mida' : 'el DOT'}: '
          'afegiu una foto centrada en aquesta part.';
    } else if (combinada.dades.carrega == null ||
        combinada.dades.velocitat == null) {
      _avis =
          "No s'han llegit la càrrega i la velocitat: escriviu-les a les caselles "
          '(per exemple 94 i W).';
    }
    _alternativesMida = _midesDubtoses(combinada.dades.mida);
  });

  /// Les mides possibles si alguna lletra llegida pot ser més d'una xifra. La
  /// triada ara va primer. Buida si no hi ha dubte.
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
    if (_dades?.mida == null) return;
    final habituals = _alternativesMida.where(_habitual).toList();
    if (habituals.length == 1 && habituals.single != _alternativesMida.first) {
      triaMida(habituals.single);
    }
  }

  /// Hi ha caselles de la mida escrites, però no n'hi ha prou per desar-la.
  bool get midaIncompleta =>
      _dades?.mida == null &&
      const [
        CampFlanc.amplada,
        CampFlanc.perfil,
        CampFlanc.construccio,
        CampFlanc.llanta,
      ].any((c) => camp(c).isNotEmpty);

  /// El recepcionista tria la mida bona entre les possibles.
  void triaMida(String mida) {
    if (_dades?.mida?.toString() == mida) return;
    final triada = _caselles(llegeixText(mida));
    _canvia(() {
      for (final c in const [
        CampFlanc.amplada,
        CampFlanc.perfil,
        CampFlanc.construccio,
        CampFlanc.llanta,
      ]) {
        _camps[c] = triada[c]!;
        _aMa.add(c);
      }
      _desaCaselles();
      _alternativesMida = [mida, ..._alternativesMida.where((m) => m != mida)];
    });
  }

  /// El recepcionista escriu una casella, amb foto o sense.
  void canviaCamp(CampFlanc camp, String text) => _canvia(() {
    _camps[camp] = text.trim();
    _aMa.add(camp);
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
    notifyListeners();
  }
}
