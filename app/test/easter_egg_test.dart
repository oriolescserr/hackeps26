// Tests de l'easter egg del lorem ipsum.

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/core/lorem.dart';
import 'package:rodi_vision/core/tema.dart';
import 'package:rodi_vision/pantalles/info/pantalla_info.dart';
import 'package:rodi_vision/widgets/barra_rodi.dart';
import 'package:rodi_vision/widgets/easter_egg.dart';

void main() {
  test('el lorem té tantes paraules com el text', () {
    expect(
      loremIpsum('• Llegeix el flanc del pneumàtic amb una foto.'),
      '• Lorem ipsum dolor sit amet consectetur adipiscing elit.',
    );
    expect(loremIpsum('OBRIR LA REVISIÓ'), 'LOREM IPSUM DOLOR');
    expect(loremIpsum('1.6 mm\n— 4'), '1.6 lorem\n— 4');
  });

  test('calen cinc tocs seguits per activar-lo i cinc per tornar', () {
    final egg = EasterEgg();
    var ara = DateTime(2026);
    void toc([int ms = 200]) {
      ara = ara.add(Duration(milliseconds: ms));
      egg.toc(ara);
    }

    for (var i = 0; i < 4; i++) {
      toc();
    }
    toc(3000); // Massa tard: torna a comptar.
    expect(egg.actiu, isFalse);
    for (var i = 0; i < 4; i++) {
      toc();
    }
    expect(egg.actiu, isTrue);
    toc(5000);
    for (var i = 0; i < 3; i++) {
      toc();
    }
    expect(egg.actiu, isTrue);
    toc();
    expect(egg.actiu, isFalse);
  });

  testWidgets('el logotip de la HackEPS activa i desactiva el lorem', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: temaRodi(),
        builder: (context, child) => AmbitEasterEgg(child: child!),
        home: const PantallaInfo(),
      ),
    );
    final logo = find.bySemanticsLabel('HackEPS, 10a edició');
    await tester.scrollUntilVisible(logo, 200);
    // Sense carregar la imatge, el logotip no té alçada i no es pot tocar.
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/logo-hackeps.png'),
        tester.element(logo),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(logo);
    await tester.pumpAndSettle();

    for (var i = 0; i < 5; i++) {
      await tester.tap(logo);
    }
    await tester.pump();
    expect(find.text('LOREM IPSUM'), findsWidgets);
    expect(find.text('FET AMB'), findsNothing);

    await tester.ensureVisible(logo);
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await tester.tap(logo);
    }
    await tester.pump();
    expect(find.text('FET AMB'), findsOneWidget);
  });

  testWidgets('la capçalera de sota no es mou quan canvia el lorem', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: temaRodi(),
        builder: (context, child) => AmbitEasterEgg(child: child!),
        // Com l'inici: depèn de l'easter egg i es redibuixa quan canvia.
        home: Builder(
          builder: (context) => Scaffold(
            appBar: BarraRodi(
              accions: [
                IconButton(onPressed: () {}, icon: const Icon(Icons.info)),
              ],
            ),
            body: Text(textEgg(context, 'Inici')),
          ),
        ),
      ),
    );
    double marge() => tester.widget<AppBar>(find.byType(AppBar)).titleSpacing!;
    expect(marge(), 18);

    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await tester.pumpAndSettle();
    var ara = DateTime(2026);
    for (var i = 0; i < 5; i++) {
      easterEgg.toc(ara = ara.add(const Duration(milliseconds: 100)));
    }
    await tester.pump();
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();

    expect(marge(), 18);
  });
}
