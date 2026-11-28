import 'package:flutter/foundation.dart';

import '../../flanc/desenrotlla.dart';

/// Les línies de text que el recepcionista marca sobre una foto del flanc.
class ControladorLinies extends ChangeNotifier {
  /// Alçada de la franja a cada costat de la línia, en proporció a la seva
  /// longitud. Amb la mida del flanc, un 6% agafa les lletres senceres.
  static const alcadaPerDefecte = 0.06;

  final _punts = <Punt>[];
  final _franges = <String>[];
  double _alcada = alcadaPerDefecte;

  List<Punt> get punts => List.unmodifiable(_punts);
  List<String> get franges => List.unmodifiable(_franges);
  double get alcada => _alcada;

  /// L'arc marcat, quan ja hi ha els tres punts.
  Arc? get arc =>
      _punts.length == 3 ? Arc(_punts[0], _punts[1], _punts[2]) : null;

  /// Píxels de la foto a banda i banda de la línia.
  double? get migAlt => switch (arc) {
    final a? => a.longitud * _alcada,
    null => null,
  };

  String get instruccio => switch (_punts.length) {
    0 => 'Toqueu el mig de les lletres al principi de la línia (per exemple, el 2 de 205/55 R16).',
    1 => 'Ara el mig de la mateixa línia.',
    2 => 'I el final de la línia.',
    _ =>
      'Comproveu que la franja agafa les lletres senceres i afegiu la línia.',
  };

  void afegeixPunt(Punt p) {
    if (_punts.length < 3) _canvia(() => _punts.add(p));
  }

  void desfes() {
    if (_punts.isNotEmpty) _canvia(_punts.removeLast);
  }

  void canviaAlcada(double alcada) => _canvia(() => _alcada = alcada);

  /// Guarda la franja ja redreçada i deixa la foto a punt per a una altra línia.
  void guardaFranja(String cami) => _canvia(() {
    _franges.add(cami);
    _punts.clear();
  });

  void _canvia(void Function() canvi) {
    canvi();
    notifyListeners();
  }
}
