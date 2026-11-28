import 'package:flutter/foundation.dart';

import '../../contracte/model.dart';
import '../../contracte/taules.dart';
import '../../dades/client_taller.dart';
import '../../flanc/consens.dart';
import '../../flanc/dubtes.dart';
import '../../flanc/lector_text.dart';
import '../../flanc/preparador_imatge.dart';
import '../../flanc/regles.dart';

/// La lògica d'una roda, separada de la pantalla perquè es pugui provar sense
/// càmera ni xarxa (test/controlador_roda_test.dart).
/// Una foto del flanc i el que n'ha llegit cada versió.
class FotoFlanc {
  const FotoFlanc({
    required this.cami,
    required this.lectures,
    required this.text,
    this.textos = const [],
    this.franges = 0,
  });

  /// El text cru de cada versió, per buscar-hi lletres dubtoses.
  final List<String> textos;
  final String cami;

  /// Línies de text marcades i redreçades d'aquesta foto.
  final int franges;
  final List<DadesFlanc> lectures;

  /// El text de la versió que ha trobat més camps.
  final String text;

  int get campsTrobats => lectures.isEmpty
      ? 0
      : lectures.map(puntuacio).reduce((a, b) => a > b ? a : b);
}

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
       _textFlanc = inicial?.flanc?.textCanonic ?? '',
       _origenFlanc = inicial?.origen.flanc,
       _profunditat = inicial?.profunditatMm ?? const Profunditat(),
       _origenProfunditat = inicial?.origen.profunditat;

  final LectorText lector;
  final PreparadorImatge preparador;
  final ClientTaller taller;
  final String vehicleId;
  final Posicio posicio;

  DadesFlanc? _dades;
  String? _textOcr;
  String _textFlanc;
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

  /// La línia que veu i corregeix el recepcionista.
  String get textFlanc => _textFlanc;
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

  /// Llegeix una foto més (totes les seves versions, i les línies redreçades si
  /// n'hi ha) i torna a votar amb totes. La foto i les seves línies són un sol vot.
  Future<void> afegeixFoto(
    String camiImatge, {
    List<String> franges = const [],
  }) async {
    final numero = _fotos.length + 1;
    _canvia(() {
      _ocupat = true;
      _error = null;
      _progres = 'Preparant la foto $numero…';
    });
    try {
      final versions = [
        for (final franja in franges)
          ...await preparador.variantsFranja(franja),
        ...await preparador.variants(camiImatge),
      ];
      final lectures = <DadesFlanc>[];
      final textos = <String>[];
      var millorText = '';
      var millorPunts = -1;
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
      _fotos.add(
        FotoFlanc(
          cami: camiImatge,
          lectures: lectures,
          text: millorText,
          textos: textos,
          franges: franges.length,
        ),
      );
      _recombina();
      _triaHabitual();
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
    _dades = combinada.dades;
    _textOcr = textos.join('\n---\n');
    _origenFlanc = Origen.ocr;
    final trobats = combinada.vots.length;
    final cru = textos
        .join(' ')
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .join(' ');
    _textFlanc = trobats > 0 ? combinada.dades.textCanonic : cru;
    if (textos.isEmpty) {
      _avis =
          "No s'ha trobat cap text. Acosteu-vos, enfoqueu les lletres i il·lumineu "
          'de costat (una llanterna rasant, no el flaix).';
    } else if (trobats == 0) {
      _avis =
          "S'ha llegit text però cap dada del pneumàtic. Afegiu una foto més a prop "
          'de la mida (205/55 R16...) o corregiu el text.';
    } else if (combinada.dades.mida == null || combinada.dades.dot == null) {
      _avis =
          'Falta ${combinada.dades.mida == null ? 'la mida' : 'el DOT'}: '
          'afegiu una foto centrada en aquesta part.';
    } else if (combinada.dades.carrega == null ||
        combinada.dades.velocitat == null) {
      _avis =
          "No s'han llegit la càrrega i la velocitat: escriviu-les a la lectura "
          'darrere la mida (per exemple 94W).';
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

  /// El recepcionista tria la mida bona entre les possibles.
  void triaMida(String mida) {
    final actual = _dades?.mida?.toString();
    if (actual == mida) return;
    corregeixText(
      actual == null
          ? '$mida $_textFlanc'.trim()
          : _textFlanc.replaceFirst(actual, mida),
    );
    _alternativesMida = [mida, ..._alternativesMida.where((m) => m != mida)];
    notifyListeners();
  }

  /// El recepcionista esmena la línia: es torna a interpretar a l'instant.
  void corregeixText(String text) => _canvia(() {
    _textFlanc = text;
    _dades = llegeixText(text);
    _origenFlanc = _textOcr == null ? Origen.manual : Origen.corregit;
  });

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
