import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/app.dart';
import 'package:rodi_vision/contracte/model.dart';
import 'package:rodi_vision/core/progres.dart';
import 'package:rodi_vision/core/tema.dart';
import 'package:rodi_vision/dades/taller.dart';
import 'package:rodi_vision/flanc/lector_text.dart';
import 'package:rodi_vision/flanc/preparador_imatge.dart';
import 'package:rodi_vision/pantalles/vehicle/pantalla_vehicle.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _LectorFals implements LectorText {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PreparadorFals implements PreparadorImatge {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('avisa del que falta i cada part porta on s\'edita', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final fotos = (await tester.runAsync(
      () => Directory.systemTemp.createTemp(),
    ))!;
    addTearDown(() => fotos.deleteSync(recursive: true));
    const canal = MethodChannel('plugins.flutter.io/path_provider');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      canal,
      (_) async => fotos.path,
    );
    SharedPreferences.setMockInitialValues({});
    final taller = Taller(await SharedPreferences.getInstance());
    final vehicle = await taller.desaVehicle(
      const Vehicle(
        id: '6f1c2a9e-3b4d-4c8e-9a1f-2d3e4f5a6b7c',
        matricula: '1234KLM',
        pneumatics: {
          Posicio.de: Pneumatic(profunditatMm: Profunditat(centre: 6)),
        },
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: temaRodi(),
        home: PantallaVehicle(
          serveis: Serveis(
            taller: taller,
            lector: _LectorFals(),
            preparador: _PreparadorFals(),
          ),
          vehicle: vehicle,
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey(Pas.informe)));
    await tester.pumpAndSettle();
    expect(find.text('Revisió incompleta'), findsOneWidget);
    expect(find.text('Falten dades de les quatre rodes'), findsOneWidget);
    expect(find.text('–'), findsNWidgets(7));

    // Tocar la fila obre aquella roda pel flanc; en desar-la es
    // torna a l'informe amb la dada nova.
    await tester.ensureVisible(find.text('6,0 mm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('6,0 mm'));
    await tester.pumpAndSettle();
    expect(find.text('Flanc - Davanter esquerre'), findsOneWidget);
    await tester.tap(find.text('PROFUNDITAT'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), '1,2');
    await tester.tap(find.text('DESA LA RODA'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    expect(find.text('1,2 mm'), findsOneWidget);
    expect(find.text('Cal canviar pneumàtics ara'), findsOneWidget);

    await tester.ensureVisible(find.text('Cap dany apuntat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cap dany apuntat'));
    await tester.pumpAndSettle();
    expect(find.text('VEURE INFORME'), findsOneWidget);
  });
}
