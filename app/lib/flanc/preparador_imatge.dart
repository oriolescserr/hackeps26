import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import 'desenrotlla.dart';

/// Fa versions d'una foto del flanc per donar més oportunitats a l'OCR.
///
/// El text del flanc és goma negra en relleu sobre goma negra: el que el fa llegible
/// és l'ombra de les lletres. Igualar l'histograma estira aquest poc contrast, la
/// versió invertida ajuda quan l'ombra queda clara, i els girs cobreixen el text
/// que ressegueix el cercle del pneumàtic.
abstract interface class PreparadorImatge {
  /// Camins de les versions a llegir. La primera és sempre la foto original.
  Future<List<String>> variants(String cami);

  /// Versions d'una línia ja redreçada: a diverses escales, tal qual i girada 180°
  /// (per si el text estava cap per avall). Normalitzar-la empitjora ML Kit, per
  /// això no es toca el contrast.
  Future<List<String>> variantsFranja(String cami);
}

class PreparadorImatgeReal implements PreparadorImatge {
  static const costatMaxim = 2000;
  static const girs = [90, 180, 270];

  @override
  Future<List<String>> variants(String cami) async {
    final dir = (await getTemporaryDirectory()).path;
    final base = '$dir/flanc_${DateTime.now().microsecondsSinceEpoch}';
    // Fora del fil de la interfície: descodificar una foto de 12 Mpx triga.
    return Isolate.run(() => fesVariants(cami, base));
  }

  /// Escales de cada línia redreçada: ML Kit llegeix diferent cada mida, i la
  /// votació tria el valor que més es repeteix.
  static const escalesFranja = [1.0, 0.75, 1.5];

  @override
  Future<List<String>> variantsFranja(String cami) async {
    // Al costat de la franja: se'n poden preparar unes quantes alhora.
    final base = cami.replaceFirst(RegExp(r'\.jpg$'), '_versio');
    return Isolate.run(() {
      final franja = img.decodeImage(File(cami).readAsBytesSync());
      if (franja == null) return [cami];
      final camins = <String>[];
      for (final escala in escalesFranja) {
        final mida = escala == 1.0
            ? franja
            : img.copyResize(
                franja,
                width: (franja.width * escala).round(),
                interpolation: img.Interpolation.cubic,
              );
        for (final graus in [0, 180]) {
          if (escala == 1.0 && graus == 0) {
            camins.add(cami);
            continue;
          }
          final desti = '${base}_${(escala * 100).round()}_$graus.jpg';
          final versio = graus == 0 ? mida : img.copyRotate(mida, angle: 180);
          File(desti).writeAsBytesSync(img.encodeJpg(versio, quality: 92));
          camins.add(desti);
        }
      }
      return camins;
    });
  }
}

/// Foto preparada per marcar-hi línies: orientació aplicada i mida limitada.
typedef FotoBase = ({String cami, int ample, int alt});

/// Prepara la foto i en treu franges redreçades. Tot fora del fil de la interfície.
class EinesFoto {
  const EinesFoto();

  static const costatMaxim = 3000;

  Future<FotoBase> base(String cami) async {
    final desti =
        '${(await getTemporaryDirectory()).path}/'
        'base_${DateTime.now().microsecondsSinceEpoch}.jpg';
    return Isolate.run(() {
      final original = img.decodeImage(File(cami).readAsBytesSync());
      if (original == null) throw FormatException("No s'ha pogut obrir $cami");
      var foto = img.bakeOrientation(original);
      if (max(foto.width, foto.height) > costatMaxim) {
        foto = foto.width >= foto.height
            ? img.copyResize(
                foto,
                width: costatMaxim,
                interpolation: img.Interpolation.average,
              )
            : img.copyResize(
                foto,
                height: costatMaxim,
                interpolation: img.Interpolation.average,
              );
      }
      File(desti).writeAsBytesSync(img.encodeJpg(foto, quality: 95));
      return (cami: desti, ample: foto.width, alt: foto.height);
    });
  }

  /// Alçades que es llegeixen, en proporció a la de l'àrea pintada: el dit no sempre
  /// va pel mig de les lletres.
  static const alcades = [.8, 1.15, 1.6];

  /// La línia repassada amb el dit, redreçada i desada en un fitxer per alçada. `gruix`
  /// és el de l'àrea pintada, en píxels de la foto.
  Future<List<String>> franges(FotoBase base, Arc arc, double gruix) async {
    final desti =
        '${(await getTemporaryDirectory()).path}/'
        'franja_${DateTime.now().microsecondsSinceEpoch}';
    return Future.wait([
      for (final (i, alcada) in alcades.indexed)
        _franja(base.cami, arc, gruix / 2 * alcada, '${desti}_$i.jpg'),
    ]);
  }
}

// Fora de la classe perquè el fil només s'endugui el que necessita.
Future<String> _franja(String foto, Arc arc, double migAlt, String desti) =>
    Isolate.run(() {
      final gris = img.grayscale(
        img.decodeImage(File(foto).readAsBytesSync())!,
      );
      final recta = desenrotlla(gris, arc, migAlt: migAlt, ampleMaxim: 1600);
      File(desti).writeAsBytesSync(img.encodeJpg(recta, quality: 95));
      return desti;
    });

/// Escriu les versions al costat de `base` i en torna els camins (original primer).
List<String> fesVariants(String cami, String base) {
  final original = img.decodeImage(File(cami).readAsBytesSync());
  if (original == null) return [cami];
  var foto = img.bakeOrientation(original);
  final costat = foto.width > foto.height ? foto.width : foto.height;
  if (costat > PreparadorImatgeReal.costatMaxim) {
    foto = foto.width >= foto.height
        ? img.copyResize(foto, width: PreparadorImatgeReal.costatMaxim)
        : img.copyResize(foto, height: PreparadorImatgeReal.costatMaxim);
  }
  final igualada = img.histogramEqualization(img.grayscale(foto));
  final versions = <String, img.Image>{
    'igualada': igualada,
    'invertida': img.invert(igualada.clone()),
    for (final graus in PreparadorImatgeReal.girs)
      'girada$graus': img.copyRotate(igualada, angle: graus),
  };
  return [
    cami,
    for (final MapEntry(:key, :value) in versions.entries)
      (File(
        '${base}_$key.jpg',
      )..writeAsBytesSync(img.encodeJpg(value, quality: 92))).path,
  ];
}

/// Sense versions: per als tests i per comparar.
class SenseVariants implements PreparadorImatge {
  const SenseVariants();

  @override
  Future<List<String>> variants(String cami) async => [cami];

  @override
  Future<List<String>> variantsFranja(String cami) async => [cami];
}
