import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/domain/entities/checklist_item.dart';
import 'package:panel_pendientes/presentation/widgets/editor_checklist.dart';

void main() {
  testWidgets('Enter agrega el paso y el campo sigue listo para el siguiente', (tester) async {
    var pasos = <ChecklistItem>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (_, setState) => EditorChecklist(pasos: pasos, alCambiar: (v) => setState(() => pasos = v)),
        ),
      ),
    ));
    final campo = find.widgetWithText(TextField, 'Agregar un paso…');
    await tester.tap(campo);
    await tester.enterText(campo, 'Uno');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, 'Agregar un paso…'), 'Dos');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(pasos.map((p) => p.texto), ['Uno', 'Dos']);
    final editable = tester.widget<EditableText>(
        find.descendant(of: find.widgetWithText(TextField, 'Agregar un paso…'), matching: find.byType(EditableText)));
    expect(editable.focusNode.hasFocus, isTrue);
  });

  testWidgets('se puede editar el texto de un paso y marcarlo como hecho', (tester) async {
    var pasos = const [ChecklistItem(texto: 'Cotizar', hecho: false)];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (_, setState) => EditorChecklist(pasos: pasos, alCambiar: (v) => setState(() => pasos = v)),
        ),
      ),
    ));
    await tester.tap(find.byTooltip('Editar paso'));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, 'Cotizar'), 'Cotizar luces');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(pasos.single.texto, 'Cotizar luces');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(pasos.single.hecho, isTrue);
  });
}
