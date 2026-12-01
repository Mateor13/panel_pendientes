import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/presentation/widgets/pantalla_carga.dart';

void main() {
  testWidgets('muestra el logo y el texto, y avisa si tarda más de lo normal', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PantallaCarga()));
    expect(find.text('Pendientes'), findsOneWidget);
    expect(find.text('Cargando tus pendientes…'), findsOneWidget);
    expect(find.bySemanticsLabel('Pendientes'), findsWidgets); // el logo
    expect(find.ancestor(of: find.byType(Image), matching: find.byType(ScaleTransition)), findsOneWidget); // late
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.textContaining('tardando'), findsNothing);

    await tester.pump(const Duration(seconds: 9));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Está tardando más de lo normal. Un momento…'), findsOneWidget);

    // Al quitarla (llegaron los datos) no queda nada pendiente: ni el temporizador ni la animación.
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
  });

  testWidgets('con las animaciones del sistema desactivadas, el logo no late', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: MediaQuery(data: MediaQueryData(disableAnimations: true), child: PantallaCarga(texto: 'Abriendo…')),
    ));
    expect(find.text('Abriendo…'), findsOneWidget);
    expect(find.ancestor(of: find.byType(Image), matching: find.byType(ScaleTransition)), findsNothing);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
  });
}
