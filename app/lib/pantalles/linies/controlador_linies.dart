import 'package:flutter/foundation.dart';

import '../../flanc/desenrotlla.dart';

/// El que el recepcionista repassa amb el dit sobre una foto del flanc.
class ControladorLinies extends ChangeNotifier {
  /// Part del costat llarg de la foto que ha de fer un traç perquè compti.
  static const tracMinim = 0.05;

  final _trac = <Punt>[];
  Arc? _arc;

  /// Per on passa el dit, en píxels de la foto.
  List<Punt> get trac => List.unmodifiable(_trac);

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
