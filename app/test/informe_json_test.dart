import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/app.dart';
import 'package:rodi_vision/contracte/model.dart';
import 'package:rodi_vision/core/tema.dart';
import 'package:rodi_vision/dades/taller.dart';
import 'package:rodi_vision/flanc/lector_text.dart';
import 'package:rodi_vision/flanc/preparador_imatge.dart';
import 'package:rodi_vision/pantalles/informe/pantalla_informe.dart';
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
  testWidgets('el JSON descarregat és el vehicle del contracte', (
    tester,
  ) async {
    final desats = <String, Uint8List>{};
    SharedPreferences.setMockInitialValues({});
    final taller = Taller(await SharedPreferences.getInstance());
    final vehicle = await taller.desaVehicle(Vehicle.nou('1234KLM'));
    await tester.pumpWidget(
      MaterialApp(
        theme: temaRodi(),
        home: PantallaInforme(
          serveis: Serveis(
            taller: taller,
            lector: _LectorFals(),
            preparador: _PreparadorFals(),
          ),
          vehicle: vehicle,
          desaFitxer: (nom, mime, bytes) async {
            desats[nom] = bytes;
            return 'Baixades/$nom';
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Descarregar JSON'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descarregar JSON'));
    await tester.pump();
    await tester.pump();

    final MapEntry(key: nom, value: bytes) = desats.entries.single;
    expect(nom, allOf(startsWith('informe_1234KLM_'), endsWith('.json')));
    final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    expect(json, jsonDecode(jsonEncode(vehicle.toJson())));
    expect(find.textContaining('JSON desat'), findsOneWidget);
  });
}
