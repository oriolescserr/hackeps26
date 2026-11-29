import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/core/tema.dart';
import 'package:rodi_vision/widgets/barra_rodi.dart';

void main() {
  Future<NavigatorState> obre(WidgetTester tester, Widget sobre) async {
    await tester.pumpWidget(
      MaterialApp(theme: temaRodi(), home: const Text('Inici')),
    );
    final navegador = tester.state<NavigatorState>(find.byType(Navigator));
    for (final pantalla in [const Scaffold(), sobre]) {
      navegador.push(MaterialPageRoute<void>(builder: (_) => pantalla));
      await tester.pumpAndSettle();
    }
    // Sense la imatge carregada, el logotip no fa amplada i no es pot tocar.
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/logo-vision.png'),
        tester.element(find.byType(Image)),
      ),
    );
    await tester.pumpAndSettle();
    return navegador;
  }

  testWidgets('tocar el logotip torna a l\'inici', (tester) async {
    final navegador = await obre(tester, const Scaffold(appBar: BarraRodi()));

    await tester.tap(find.bySemanticsLabel('Rodi Vision'));
    await tester.pumpAndSettle();

    expect(find.text('Inici'), findsOneWidget);
    expect(navegador.canPop(), isFalse);
  });

  testWidgets('amb onInici, la pantalla decideix què passa', (tester) async {
    var tocs = 0;
    final navegador = await obre(
      tester,
      Scaffold(appBar: BarraRodi(onInici: () => tocs++)),
    );

    await tester.tap(find.bySemanticsLabel('Rodi Vision'));
    await tester.pumpAndSettle();

    expect(tocs, 1);
    expect(navegador.canPop(), isTrue);
  });
}
