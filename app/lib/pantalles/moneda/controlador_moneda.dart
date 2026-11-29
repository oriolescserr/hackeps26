import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../profunditat/detecta_cercle.dart';
import '../../profunditat/ellipse.dart';
import '../../profunditat/moneda.dart';

enum FaseMoneda { vora, goma }

/// Tot el que DESFÉS ha de poder recuperar.
typedef _Estat = ({
  FaseMoneda fase,
  List<Offset> vora,
  List<Offset> goma,
  List<Offset> nansAuto,
  List<Offset> nansEllipse,
  Ellipse? ellipse,
  bool automatica,
});

/// Els punts de la foto (trobats sols o marcats pel recepcionista) i el resultat.
class ControladorMoneda extends ChangeNotifier {
  static const puntsRecomanats = 6;
  static const diametreMinimPx = 300.0;
  static const errorMaximMm = 0.3;

  /// Quants punts de la vora es poden arrossegar quan la moneda s'ha trobat sola.
  static const puntsEditables = 8;

  Moneda _moneda = Moneda.unEuro;
  FaseMoneda _fase = FaseMoneda.vora;
  final _vora = <Offset>[];
  final _goma = <Offset>[];

  /// Mostra de la vora trobada sola (cercle): són els punts que s'arrosseguen. Fins
  /// que se'n mou algun, la mesura segueix fent servir tots els punts de [_vora].
  final _nansAuto = <Offset>[];

  /// Punts de la vora de l'el·lipse trobada sola; en moure'n un, s'ajusta de nou.
  final _nansEllipse = <Offset>[];
  Ellipse? _ellipse;
  bool _buscant = false;
  bool _automatica = false;

  /// Com era tot abans de cada pas fet a mà, per desfer-los d'un en un.
  final _historial = <_Estat>[];

  /// Un arrossegament són molts moviments però un sol pas.
  bool _arrossegant = false;

  Moneda get moneda => _moneda;
  FaseMoneda get fase => _fase;
  List<Offset> get vora => List.unmodifiable(_vora);
  List<Offset> get goma => List.unmodifiable(_goma);

  Cercle? get cercle => ajustaCercle(_vora);

  /// Els punts de la vora que es poden arrossegar, en píxels de la foto: els marcats
  /// a mà o, si la moneda s'ha trobat sola, una mostra de la vora trobada.
  List<Offset> get nansVora => List.unmodifiable(
    _ellipse != null
        ? _nansEllipse
        : (_nansAuto.isNotEmpty ? _nansAuto : _vora),
  );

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
    _ when _automatica => 'Trobada. Ajusteu els punts si cal.',
    FaseMoneda.vora =>
      '1. Toqueu la vora de la moneda (${nansVora.length}/$puntsRecomanats).',
    FaseMoneda.goma when _goma.length < 2 =>
      '2. Toqueu la goma a cada costat (${_goma.length}/2).',
    FaseMoneda.goma => 'Fet. Ajusteu els punts si cal.',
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
    // A la moneda trobada sola s'ajusten els punts que hi ha, no se'n posen de nous.
    if (_automatica) return;
    if (_fase == FaseMoneda.vora) {
      _desa();
      _vora.add(punt);
    } else if (_goma.length < 2) {
      _desa();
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
    _nansEllipse
      ..clear()
      ..addAll([
        for (var i = 0; i < puntsEditables; i++)
          vora.punt(i * 2 * pi / puntsEditables),
      ]);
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
      _nansAuto.addAll(_mostra(_vora, puntsEditables));
    } else {
      _buida();
    }
  });

  void passaAGoma() {
    if (!potPassarAGoma) return;
    _canvia(() {
      _desa();
      _fase = FaseMoneda.goma;
    });
  }

  /// Mou el punt [i] de [nansVora] a [punt]. Si la moneda s'ha trobat sola, la vora
  /// passa a ser només els punts de la mostra i deixa de ser automàtica.
  void movaVora(int i, Offset punt) => _canvia(() {
    final nans = nansVora;
    if (i < 0 || i >= nans.length || nans[i] == punt) return;
    _desaArrossegament();
    _automatica = false;
    if (_ellipse != null) {
      _nansEllipse[i] = punt;
      final ajustada = ajustaEllipses([_nansEllipse]);
      if (ajustada != null) _ellipse = ajustada.first;
      return;
    }
    _passaAManual();
    _vora[i] = punt;
  });

  /// Mou el punt [i] (0 o 1) de la línia de la goma a [punt].
  void movaGoma(int i, Offset punt) => _canvia(() {
    if (i < 0 || i >= _goma.length || _goma[i] == punt) return;
    _desaArrossegament();
    _automatica = false;
    _goma[i] = punt;
  });

  /// S'ha deixat anar el punt: el proper moviment ja és un altre pas.
  void acabaArrossegament() => _arrossegant = false;

  /// Torna a com era tot abans de l'últim pas fet a mà. Si no n'hi ha cap, treu el
  /// que l'app ha trobat sola, per poder-ho marcar a mà.
  void desfes() => _canvia(() {
    _arrossegant = false;
    if (_historial.isNotEmpty) {
      _recupera(_historial.removeLast());
      return;
    }
    _automatica = false;
    _passaAManual();
    if (_goma.isNotEmpty) {
      _goma.removeLast();
    } else if (_fase == FaseMoneda.goma) {
      _fase = FaseMoneda.vora;
      _ellipse = null;
      _nansEllipse.clear();
    } else if (_vora.isNotEmpty) {
      _vora.removeLast();
    }
  });

  void reinicia() => _canvia(_buida);

  void _desaArrossegament() {
    if (!_arrossegant) _desa();
    _arrossegant = true;
  }

  void _desa() => _historial.add((
    fase: _fase,
    vora: List.of(_vora),
    goma: List.of(_goma),
    nansAuto: List.of(_nansAuto),
    nansEllipse: List.of(_nansEllipse),
    ellipse: _ellipse,
    automatica: _automatica,
  ));

  void _recupera(_Estat e) {
    void posa(List<Offset> desti, List<Offset> punts) => desti
      ..clear()
      ..addAll(punts);
    posa(_vora, e.vora);
    posa(_goma, e.goma);
    posa(_nansAuto, e.nansAuto);
    posa(_nansEllipse, e.nansEllipse);
    _fase = e.fase;
    _ellipse = e.ellipse;
    _automatica = e.automatica;
  }

  /// La vora trobada sola passa a ser només la mostra de punts, que ja es pot editar.
  void _passaAManual() {
    if (_nansAuto.isEmpty) return;
    _vora
      ..clear()
      ..addAll(_nansAuto);
    _nansAuto.clear();
  }

  /// [n] punts repartits per la vora, ordenats per l'angle al voltant del cercle.
  static List<Offset> _mostra(List<Offset> punts, int n) {
    if (punts.length <= n) return List.of(punts);
    final centre = ajustaCercle(punts)?.centre;
    if (centre == null) return List.of(punts.take(n));
    final ordenats = List.of(punts)
      ..sort(
        (a, b) => atan2(
          a.dy - centre.dy,
          a.dx - centre.dx,
        ).compareTo(atan2(b.dy - centre.dy, b.dx - centre.dx)),
      );
    return [
      for (var i = 0; i < n; i++)
        ordenats[(i * (ordenats.length - 1) / (n - 1)).round()],
    ];
  }

  void _buida() {
    _historial.clear();
    _arrossegant = false;
    _vora.clear();
    _goma.clear();
    _nansAuto.clear();
    _nansEllipse.clear();
    _ellipse = null;
    _fase = FaseMoneda.vora;
    _automatica = false;
  }

  void _canvia(void Function() canvi) {
    canvi();
    notifyListeners();
  }
}
