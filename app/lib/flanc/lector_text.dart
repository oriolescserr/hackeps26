import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Llegeix el text d'una foto. És una interfície per poder canviar de motor d'OCR
/// o provar l'app sense càmera (vegeu test/controlador_roda_test.dart).
abstract interface class LectorText {
  Future<String> llegeix(String camiImatge);
  Future<void> tanca();
}

/// ML Kit al mateix mòbil: sense xarxa, i la foto no surt del dispositiu.
class LectorTextMlKit implements LectorText {
  final _reconeixedor = TextRecognizer(script: TextRecognitionScript.latin);

  @override
  Future<String> llegeix(String camiImatge) async {
    final resultat = await _reconeixedor.processImage(
      InputImage.fromFilePath(camiImatge),
    );
    return resultat.text;
  }

  @override
  Future<void> tanca() => _reconeixedor.close();
}
