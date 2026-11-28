import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../profunditat/detecta_cercle.dart';
import '../../profunditat/ellipse.dart';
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
  Ellipse? _ellipse;
  bool _buscant = false;
  bool _automatica = false;

  Moneda get moneda => _moneda;
  FaseMoneda get fase => _fase;
  List<Offset> get vora => List.unmodifiable(_vora);
  List<Offset> get goma => List.unmodifiable(_goma);

  Cercle? get cercle => ajustaCercle(_vora);

  /// La vora trobada sola; null si es marca a mà.
  Ellipse? get ellipse => _ellipse;
  bool get buit => _vora.isEmpty && _ellipse == null;
  bool get potPassarAGoma => _fase == FaseMoneda.vora && cercle != null;

  /// Busca la moneda en aquest moment.
  bool get buscant => _buscant;

  /// L'app ha trobat sola la rodona i la ratlla de la goma, i la mesura passa els
  /// controls. Es deixa de ser automàtica en tocar res a mà.
  bool get automatica => _automatica;

  /// Els controls del resultat: el cercle és rodó (0,3 mm), la fondària és
  /// possible (-0,3 a 12 mm) i la moneda és prou gran a la foto (300 px).
  bool get superaControls {
    final m = mesura;
    return m != null &&
        m.errorAjustMm <= errorMaximMm &&
        m.profunditatMm >= -0.3 &&
        m.profunditatMm <= 12 &&
        2 * m.cercle.radi >= diametreMinimPx;
  }

  MesuraMoneda? get mesura {
    if (_goma.length != 2) return null;
    final goma = (_goma[0], _goma[1]);
    return switch (_ellipse) {
      final e? => mesuraInclinada(e, goma, _moneda.diametreMm),
      null => mesuraMoneda(_vora, goma, _moneda.diametreMm),
    };
  }

  /// Text del pas actual, per ensenyar a sobre de la foto.
  String get instruccio => switch (_fase) {
    FaseMoneda.vora when _buscant && _vora.isEmpty => 'Buscant la moneda…',
    _ when _automatica =>
      'Moneda i goma trobades. Si el resultat té sentit, feu-lo servir.',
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
      if (_ellipse == null && _vora.length < puntsRecomanats - 1)
        'Poques marques a la vora: en poseu $puntsRecomanats o més.',
    ];
  }

  bool get valida {
    final m = mesura;
    return m != null && m.profunditatMm >= -0.3 && m.profunditatMm <= 12;
  }

  void canviaMoneda(Moneda moneda) => _canvia(() => _moneda = moneda);

  void afegeix(Offset punt) => _canvia(() {
    _automatica = false;
    if (_fase == FaseMoneda.vora) {
      _vora.add(punt);
    } else if (_goma.length < 2) {
      _goma.add(punt);
    }
  });

  void comencaCerca() => _canvia(() => _buscant = true);

  /// El resultat de la cerca: la moneda i, si es veu clara, la línia de la goma
  /// (null el que no s'ha trobat). No trepitja res que s'hagi marcat a mà.
  void proposa(Ellipse? vora, (Offset, Offset)? goma) => _canvia(() {
    _buscant = false;
    if (vora == null || _fase != FaseMoneda.vora || _vora.isNotEmpty) return;
    _ellipse = vora;
    _fase = FaseMoneda.goma;
    if (goma != null) _goma.addAll([goma.$1, goma.$2]);
  });

  /// El resultat de la cerca sobre goma negra: punts de la vora de la moneda i la
  /// ratlla de la goma. Si la mesura no passa els controls, tot es marca a mà.
  void proposaPunts(PropostaMoneda? proposta) => _canvia(() {
    _buscant = false;
    if (proposta == null || !buit) return;
    _vora.addAll(proposta.vora);
    _goma.addAll([proposta.goma.$1, proposta.goma.$2]);
    _fase = FaseMoneda.goma;
    if (superaControls) {
      _automatica = true;
    } else {
      _buida();
    }
  });

  void passaAGoma() {
    if (potPassarAGoma) _canvia(() => _fase = FaseMoneda.goma);
  }

  void desfes() => _canvia(() {
    _automatica = false;
    if (_goma.isNotEmpty) {
      _goma.removeLast();
    } else if (_fase == FaseMoneda.goma) {
      _fase = FaseMoneda.vora;
      _ellipse = null;
    } else if (_vora.isNotEmpty) {
      _vora.removeLast();
    }
  });

  void reinicia() => _canvia(_buida);

  void _buida() {
    _vora.clear();
    _goma.clear();
    _ellipse = null;
    _fase = FaseMoneda.vora;
    _automatica = false;
  }

  void _canvia(void Function() canvi) {
    canvi();
    notifyListeners();
  }
}
