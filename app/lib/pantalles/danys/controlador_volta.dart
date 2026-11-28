import 'package:flutter/foundation.dart';

import '../../contracte/model.dart';
import '../../danys/analitzador.dart';

/// Mira un vídeo i torna els danys, o null si es cancel·la.
typedef AnalitzaVolta = Future<ResultatVolta?> Function(
  String cami, {
  void Function(int fets, int total)? progres,
  bool Function()? cancellat,
});

/// Desa la foto d'un dany al mòbil i torna on ha quedat.
typedef DesaFoto = Future<String> Function(Uint8List jpeg, String nom);

/// La volta de 360° d'un vehicle: el progrés i els danys que en surten. Viu més que
/// la pantalla, perquè es pugui anar a fer les rodes mentre es mira el vídeo.
class ControladorVolta extends ChangeNotifier {
  ControladorVolta({
    required this.vehicleId,
    required this.analitza,
    required this.desaFoto,
    required this.desa,
    DateTime Function()? ara,
  }) : _ara = ara ?? DateTime.now;

  final String vehicleId;
  final AnalitzaVolta analitza;
  final DesaFoto desaFoto;

  /// Posa els danys al vehicle: es fa encara que s'hagi sortit de la pantalla.
  final Future<void> Function(List<Dany> nous) desa;
  final DateTime Function() _ara;

  ({int fets, int total})? _progres;
  bool _mirant = false, _cancellat = false, _tancat = false;
  String? _missatge;

  bool get mirant => _mirant;
  ({int fets, int total})? get progres => _progres;

  /// El que cal dir al recepcionista: no hi ha res, o ha fallat.
  String? get missatge => _missatge;

  /// Els danys del vídeo. Null si s'ha cancel·lat o no s'ha pogut llegir.
  Future<List<Dany>?> mira(String cami) async {
    if (_mirant) return null;
    _canvia(() {
      _mirant = true;
      _cancellat = false;
      _missatge = null;
      _progres = null;
    });
    try {
      final resultat = await analitza(
        cami,
        progres: (fets, total) =>
            _canvia(() => _progres = (fets: fets, total: total)),
        cancellat: () => _cancellat || _tancat,
      );
      if (resultat == null || _cancellat || _tancat) return null;
      final danys = <Dany>[];
      for (final (i, d) in resultat.danys.indexed) {
        final n = '${i + 1}'.padLeft(2, '0');
        // El nom porta l'id: les fotos s'esborren amb el vehicle.
        final nom =
            'dany_${vehicleId}_volta_${n}_${_ara().millisecondsSinceEpoch}.jpg';
        danys.add(
          Dany(
            zona: d.troballa.zona,
            tipus: d.troballa.tipus,
            origen: 'detector',
            confianca: (d.troballa.confianca * 1000).round() / 1000,
            foto: await desaFoto(d.foto, nom),
          ),
        );
      }
      await desa(danys);
      if (danys.isEmpty) _missatge = 'El vídeo no ha trobat cap dany.';
      return danys;
    } on Object catch (e) {
      debugPrint('No s\'ha pogut mirar el vídeo: $e');
      _missatge = "No s'ha pogut mirar el vídeo. Torneu-ho a provar.";
      return null;
    } finally {
      _canvia(() {
        _mirant = false;
        _progres = null;
      });
    }
  }

  void cancella() => _canvia(() => _cancellat = true);

  void _canvia(void Function() canvi) {
    canvi();
    if (!_tancat) notifyListeners();
  }

  @override
  void dispose() {
    _tancat = true;
    super.dispose();
  }
}

/// Els danys fets a mà es queden; els del vídeo anterior deixen lloc als nous.
List<Dany> substitueixVolta(List<Dany> abans, List<Dany> nous) => [
  for (final d in abans)
    if (d.origen != 'detector') d,
  ...nous,
];
