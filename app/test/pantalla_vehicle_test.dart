import 'package:flutter/material.dart';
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
  testWidgets('cada roda diu què falta i què està fet', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    const vehicle = Vehicle(
      id: '6f1c2a9e-3b4d-4c8e-9a1f-2d3e4f5a6b7c',
      matricula: '1234KLM',
      pneumatics: {
        Posicio.de: Pneumatic(profunditatMm: Profunditat(centre: 3.2)),
      },
    );
    final serveis = Serveis(
      taller: Taller(await SharedPreferences.getInstance()),
      lector: _LectorFals(),
      preparador: _PreparadorFals(),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: temaRodi(),
        home: PantallaVehicle(serveis: serveis, vehicle: vehicle),
      ),
    );

    expect(find.text('3,2 mm'), findsOneWidget);
    expect(find.text('PLANIFICAR'), findsNothing);
    expect(find.text('Flanc'), findsNWidgets(4));
    expect(find.text('Dibuix'), findsNWidgets(3));

    // Amb dades per completar, els danys demanen confirmació.
    await tester.tap(find.text('AFEGIR DANYS'));
    await tester.pumpAndSettle();
    expect(find.text('Estàs segur?'), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);

    await tester.tap(find.text('COMPLETAR DADES'));
    await tester.pumpAndSettle();
    expect(find.text('Estàs segur?'), findsNothing);
    expect(find.text('Danys'), findsNothing);

    await tester.tap(find.text('AFEGIR DANYS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUAR IGUALMENT'));
    await tester.pumpAndSettle();
    expect(find.text('Danys'), findsOneWidget);
  });

  testWidgets('el camí de dalt salta d\'un pas a l\'altre', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final taller = Taller(await SharedPreferences.getInstance());
    final vehicle = await taller.desaVehicle(Vehicle.nou('1234KLM'));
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

    Future<void> toca(Pas pas) async {
      await tester.tap(find.byKey(ValueKey(pas)));
      await tester.pumpAndSettle();
    }

    // Pel camí no es pregunta res, encara que faltin rodes.
    await toca(Pas.informe);
    expect(find.text('Estàs segur?'), findsNothing);
    expect(find.text("COMPARTIR L'INFORME"), findsOneWidget);

    await toca(Pas.danys);
    expect(find.text('Estàs segur?'), findsNothing);
    expect(find.text('Danys'), findsOneWidget);

    await toca(Pas.informe);
    expect(find.text("COMPARTIR L'INFORME"), findsOneWidget);

    // Des de l'informe obert sobre els danys, fins a les rodes d'un salt.
    await toca(Pas.rodes);
    expect(find.text('Pneumàtics'), findsOneWidget);
    expect(find.text('Danys'), findsNothing);
  });
}
