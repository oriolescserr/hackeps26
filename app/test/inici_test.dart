import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/app.dart';
import 'package:rodi_vision/contracte/model.dart';
import 'package:rodi_vision/core/configuracio.dart';
import 'package:rodi_vision/core/tema.dart';
import 'package:rodi_vision/dades/taller_local.dart';
import 'package:rodi_vision/flanc/lector_text.dart';
import 'package:rodi_vision/flanc/preparador_imatge.dart';
import 'package:rodi_vision/pantalles/inici/pantalla_inici.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _LectorFals implements LectorText {
  @override
  Future<String> llegeix(String camiImatge) async => '';

  @override
  Future<void> tanca() async {}
}

class _PreparadorFals implements PreparadorImatge {
  @override
  Future<List<String>> variants(String cami) async => const [];

  @override
  Future<List<String>> variantsFranja(String cami) async => const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('el botó és sota la matrícula i espera el text', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final serveis = Serveis(
      configuracio: await Configuracio.carrega(),
      taller: TallerLocal(await SharedPreferences.getInstance()),
      lector: _LectorFals(),
      preparador: _PreparadorFals(),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: temaRodi(),
        home: PantallaInici(serveis: serveis),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('COMENÇAR'), findsNothing);
    expect(find.text('Escriviu la matrícula'), findsOneWidget);
    expect(find.bySemanticsLabel('Rodi Vision'), findsOneWidget);

    FilledButton boto() =>
        tester.widget<FilledButton>(find.byType(FilledButton));
    expect(boto().onPressed, isNull);

    await tester.enterText(find.byType(TextField), '1234 KLM');
    await tester.pump();
    expect(boto().onPressed, isNotNull);
    expect(find.text('Escriviu la matrícula'), findsNothing);
    expect(find.text('OBRIR LA REVISIÓ'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'HOLA');
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    expect(find.text(errorMatricula), findsOneWidget);
    expect(find.byType(PantallaInici), findsOneWidget);
  });
}
