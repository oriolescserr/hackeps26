import '../../contracte/model.dart';
import '../../flanc/regles.dart';

/// Una foto del flanc i el que n'ha llegit cada versió.
class FotoFlanc {
  const FotoFlanc({
    required this.cami,
    required this.lectures,
    required this.text,
    this.textos = const [],
    this.linies = 0,
  });

  /// El text cru de cada versió, per buscar-hi lletres dubtoses.
  final List<String> textos;
  final String cami;

  /// Línies de text que s'han repassat amb el dit en aquesta foto.
  final int linies;
  final List<DadesFlanc> lectures;

  /// El text de la versió que ha trobat més camps.
  final String text;

  int get campsTrobats => lectures.isEmpty
      ? 0
      : lectures.map(puntuacio).reduce((a, b) => a > b ? a : b);
}
