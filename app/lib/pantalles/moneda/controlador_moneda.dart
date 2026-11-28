import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../profunditat/moneda.dart';

enum FaseMoneda { vora, goma }

/// Els punts de la foto (trobats sols o marcats pel recepcionista) i el resultat.
class ControladorMoneda extends ChangeNotifier {
  static const puntsRecomanats = 6;
  static const diametreMinimPx = 300.0;
  static const errorMaximMm = 0.3;

  Moneda _moneda = Moneda.unEuro;
  FaseMoneda _fase = FaseMoneda.vora;
  final _vora = <Offset>[];
  final _goma = <Offset>[];

  Moneda get moneda => _moneda;
  FaseMoneda get fase => _fase;
  List<Offset> get vora => List.unmodifiable(_vora);
  List<Offset> get goma => List.unmodifiable(_goma);

  Cercle? get cercle => ajustaCercle(_vora);
  bool get potPassarAGoma => _fase == FaseMoneda.vora && cercle != null;

  MesuraMoneda? get mesura => _goma.length == 2
      ? mesuraMoneda(_vora, (_goma[0], _goma[1]), _moneda.diametreMm)
      : null;

  /// Text del pas actual, per ensenyar a sobre de la foto.
  String get instruccio => switch (_fase) {
    FaseMoneda.vora =>
      '1. Toqueu la vora de la moneda, ben repartit '
          '(${_vora.length} punts, millor $puntsRecomanats o més).',
    FaseMoneda.goma when _goma.length < 2 =>
      '2. Toqueu la goma on talla la moneda, a cada costat (${_goma.length}/2).',
    FaseMoneda.goma => 'Fet. Si el resultat té sentit, feu-lo servir.',
  };

  /// Avisos que fan desconfiar del resultat.
  List<String> get avisos {
    final m = mesura;
    if (m == null) return const [];
    return [
      if (m.profunditatMm < -0.3 || m.profunditatMm > 12)
        'Resultat impossible: torneu a marcar.',
      if (m.errorAjustMm > errorMaximMm)
        'Els punts no fan un cercle rodó: foto torta o punt mal posat.',
      if (2 * m.cercle.radi < diametreMinimPx)
        'La moneda surt petita: feu la foto més a prop.',
      if (_vora.length < puntsRecomanats - 1)
        'Poques marques a la vora: en poseu $puntsRecomanats o més.',
    ];
  }

  bool get valida {
    final m = mesura;
    return m != null && m.profunditatMm >= -0.3 && m.profunditatMm <= 12;
  }

  void canviaMoneda(Moneda moneda) => _canvia(() => _moneda = moneda);

  void afegeix(Offset punt) => _canvia(() {
    if (_fase == FaseMoneda.vora) {
      _vora.add(punt);
    } else if (_goma.length < 2) {
      _goma.add(punt);
    }
  });

  /// La vora trobada sola. No trepitja res que el recepcionista ja hagi marcat.
  void proposaVora(List<Offset> punts) {
    if (_fase != FaseMoneda.vora || _vora.isNotEmpty) return;
    if (ajustaCercle(punts) == null) return;
    _canvia(() {
      _vora.addAll(punts);
      _fase = FaseMoneda.goma;
    });
  }

  void passaAGoma() {
    if (potPassarAGoma) _canvia(() => _fase = FaseMoneda.goma);
  }

  void desfes() => _canvia(() {
    if (_goma.isNotEmpty) {
      _goma.removeLast();
    } else if (_fase == FaseMoneda.goma) {
      _fase = FaseMoneda.vora;
    } else if (_vora.isNotEmpty) {
      _vora.removeLast();
    }
  });

  void reinicia() => _canvia(() {
    _vora.clear();
    _goma.clear();
    _fase = FaseMoneda.vora;
  });

  void _canvia(void Function() canvi) {
    canvi();
    notifyListeners();
  }
}
