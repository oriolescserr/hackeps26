import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/app.dart';
import 'package:rodi_vision/contracte/model.dart';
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
    expect(find.text('PLANIFICAR'), findsOneWidget);
    expect(find.text('Flanc'), findsNWidgets(4));
    expect(find.text('Dibuix'), findsNWidgets(3));
  });
}
