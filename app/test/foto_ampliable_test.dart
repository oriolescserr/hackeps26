import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rodi_vision/widgets/foto_ampliable.dart';

void main() {
  testWidgets('tocar la miniatura obre la foto gran i es pot tancar', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FotoAmpliable('/no/hi/es.jpg', child: Text('miniatura')),
        ),
      ),
    );
    await tester.tap(find.text('miniatura'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    tester.takeException(); // el fitxer no existeix
    await tester.tap(find.byTooltip('Tancar la foto'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
  });
}
