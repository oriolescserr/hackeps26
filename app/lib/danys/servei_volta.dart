import 'analitzador.dart';
import 'detector.dart';
import 'lector_video.dart';

/// La volta de 360° amb els models de l'app. Es carreguen el primer cop.
class ServeiVolta {
  Future<DetectorDanys>? _detector;

  Future<ResultatVolta?> analitza(
    String cami, {
    void Function(int fets, int total)? progres,
    bool Function()? cancellat,
  }) async {
    final DetectorDanys detector;
    try {
      detector = await (_detector ??= DetectorOnnx.obre());
    } on Object {
      _detector = null;
      rethrow;
    }
    return analitzaVolta(
      cami,
      video: LectorVideoAndroid(),
      detector: detector,
      progres: progres,
      cancellat: cancellat,
    );
  }
}
