import '../../contracte/model.dart';
import '../../flanc/consens.dart';
import '../../flanc/preparador_imatge.dart';
import '../../flanc/regles.dart';

/// Una foto del flanc mentre es llegeix en segon pla. El que troba no arriba a les
/// caselles fins que s'accepta.
class LecturaFlanc {
  LecturaFlanc(this.cami);

  final String cami;

  /// El text de cada versió de la foto sencera.
  List<String> foto = const [];

  /// El text de cada versió de cada línia repassada amb el dit.
  final linies = <List<String>>[];

  /// La lectura de la foto sencera, quan ha començat.
  Future<void>? inici;

  /// Les lectures començades, acabades o no.
  final tasques = <Future<void>>[];
  int pendents = 0;

  /// Línies que encara es llegeixen.
  int liniesPendents = 0;

  /// Versions llegides i versions que s'esperen: l'avanç real.
  int fets = 0;
  int total = 0;
  bool acceptada = false;
  bool descartada = false;

  /// L'última línia o foto que no s'ha pogut llegir.
  String? error;

  bool get llegint => pendents > 0;

  /// De 0 a 1, quant s'ha llegit de l'última línia.
  double get avancLinia => linies.isEmpty
      ? 0
      : (linies.last.length /
                (EinesFoto.alcades.length *
                    PreparadorImatgeReal.escalesFranja.length *
                    2)) // cada versió, dreta i girada
            .clamp(0, 1)
            .toDouble();

  /// Les línies primer: en un empat, guanya el que s'ha repassat amb el dit.
  List<String> get textos => [...linies.expand((l) => l), ...foto];

  /// El que s'ha trobat fins ara.
  DadesFlanc get dades => combina([
    [for (final t in textos) llegeixText(t)],
  ]);
}
