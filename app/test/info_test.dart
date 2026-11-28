import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/core/tema.dart';
import 'package:rodi_vision/pantalles/info/pantalla_info.dart';

void main() {
  test('la versió és la de pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('version: ${versio.substring(1)}'));
  });

  testWidgets('la informació cap a 360 d\'ample i acaba amb la versió', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(theme: temaRodi(), home: const PantallaInfo()),
    );
    await tester.scrollUntilVisible(find.text(versio), 200);

    expect(tester.takeException(), isNull);
  });
}
