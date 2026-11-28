import 'package:flutter/foundation.dart';

import '../../flanc/desenrotlla.dart';

/// El que el recepcionista repassa amb el dit sobre una foto del flanc.
class ControladorLinies extends ChangeNotifier {
  /// Part del costat llarg de la foto que ha de fer un traç perquè compti.
  static const tracMinim = 0.05;

  /// Gruix de l'àrea pintada, en proporció al costat llarg de la foto.
  static const gruixPerDefecte = 0.09;
  static const gruixMinim = 0.03;
  static const gruixMaxim = 0.25;

  final _trac = <Punt>[];
  Arc? _arc;
  double _gruix = gruixPerDefecte;
  bool _ajustant = false;

  /// Per on passa el dit, en píxels de la foto.
  List<Punt> get trac => List.unmodifiable(_trac);

  double get gruix => _gruix;

  /// S'està movent el control del gruix: se n'ensenya una mostra.
  bool get ajustant => _ajustant;

  /// Canvia el gruix del pròxim traç.
  void canviaGruix(double gruix) => _canvia(() {
    _gruix = gruix.clamp(gruixMinim, gruixMaxim);
    _ajustant = true;
    _arc = null;
  });

  void acabaGruix() => _canvia(() => _ajustant = false);

  /// La línia que s'està llegint o l'última que s'ha llegit.
  Arc? get arc => _arc;

  void comenca(Punt p) => _canvia(() {
    _arc = null;
    _trac
      ..clear()
      ..add(p);
  });

  void mou(Punt p) => _canvia(() => _trac.add(p));

  /// En deixar anar el dit: la línia que s'ha repassat, o null si és massa curta.
  Arc? acaba(int costatFoto) {
    _canvia(() {
      _arc = Arc.trac(_trac, llargadaMinima: tracMinim * costatFoto);
      _trac.clear();
    });
    return _arc;
  }

  void _canvia(void Function() canvi) {
    canvi();
    notifyListeners();
  }
}
