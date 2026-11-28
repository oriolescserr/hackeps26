import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/core/tema.dart';
import 'package:rodi_vision/widgets/titol_pantalla.dart';

void main() {
  testWidgets('un títol llarg s\'encongeix i no canvia d\'alçada', (
    tester,
  ) async {
    Future<(double, double)> mostra(String titol) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: temaRodi(),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 324,
                child: TitolPantalla(titol, matricula: '1234KLM'),
              ),
            ),
          ),
        ),
      );
      final text = find.text(titol);
      return (
        tester.getSize(find.byType(TitolPantalla)).height,
        tester.widget<Text>(text).style!.fontSize!,
      );
    }

    final curt = await mostra('Flanc');
    final llarg = await mostra('Profunditat - Posterior esquerre');

    expect(curt.$2, 26);
    expect(llarg.$2, lessThan(26));
    expect(llarg.$1, curt.$1);
    expect(tester.takeException(), isNull);
  });
}
