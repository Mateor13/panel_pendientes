import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/presentation/widgets/esqueleto.dart';

void main() {
  testWidgets('el esqueleto de «Hoy» brilla y avisa si tarda más de lo normal', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: EsqueletoHoy())));
    expect(find.byType(Hueso), findsWidgets);
    expect(find.byType(ShaderMask), findsOneWidget);
    expect(find.bySemanticsLabel('Cargando tus pendientes'), findsOneWidget);
    expect(find.textContaining('tardando'), findsNothing);

    await tester.pump(const Duration(seconds: 9));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Está tardando más de lo normal. Un momento…'), findsOneWidget);

    // Al quitarlo (llegaron los datos) no queda nada pendiente: ni el temporizador ni la animación.
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
  });

  testWidgets('con las animaciones del sistema desactivadas, no hay brillo', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: true, size: Size(400, 800)),
        child: Scaffold(body: EsqueletoPersonas(cantidad: 3)),
      ),
    ));
    expect(find.byType(ShaderMask), findsNothing);
    expect(find.bySemanticsLabel('Cargando el personal'), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
  });

  testWidgets('en escritorio pone las métricas a la derecha sin desbordar', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: EsqueletoHoy())));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
  });
}
