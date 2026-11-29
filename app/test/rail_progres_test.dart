import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/core/progres.dart';
import 'package:rodi_vision/core/tema.dart';
import 'package:rodi_vision/widgets/rail_progres.dart';

void main() {
  Future<void> mostra(WidgetTester tester, Progres progres) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: temaRodi(),
        home: Scaffold(body: RailProgres(progres)),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<double> groc(WidgetTester tester) => tester
      .widgetList<FractionallySizedBox>(find.byType(FractionallySizedBox))
      .map((b) => b.widthFactor!)
      .toList();

  List<Container> cercles(WidgetTester tester) => tester
      .widgetList<Container>(find.byType(Container))
      .where(
        (c) =>
            c.decoration is BoxDecoration &&
            (c.decoration! as BoxDecoration).shape == BoxShape.circle,
      )
      .toList();

  testWidgets('el groc va seguit fins on s\'és, sense forats ni salts', (
    tester,
  ) async {
    // Danys ja és fet, però encara s'és a les rodes: el groc s'atura aquí.
    await mostra(tester, (fets: {Pas.matricula, Pas.danys}, actual: Pas.rodes));
    expect(groc(tester), [1, 0, 0]);
    final aRodes = cercles(tester);
    expect((aRodes[2].decoration! as BoxDecoration).color, ColorsRodi.groc);
    expect(aRodes[2].foregroundDecoration, isNull);

    // S'és a l'informe sense haver fet les rodes ni els danys: el groc hi arriba
    // igual, i el cercle saltat continua ratllat.
    await mostra(tester, (fets: {Pas.matricula}, actual: Pas.informe));
    expect(groc(tester), [1, 1, 1]);
    final aInforme = cercles(tester);
    expect((aInforme[1].decoration! as BoxDecoration).color, Colors.white);
    expect(aInforme[1].foregroundDecoration, isNotNull);
    expect((aInforme[2].decoration! as BoxDecoration).color, Colors.white);
    expect((aInforme[3].decoration! as BoxDecoration).color, ColorsRodi.groc);
  });
}
