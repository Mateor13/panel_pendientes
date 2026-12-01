import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/core/errors/app_exception.dart';
import 'package:panel_pendientes/domain/entities/avisos_correo.dart';
import 'package:panel_pendientes/domain/entities/cambios_pendiente.dart';
import 'package:panel_pendientes/domain/entities/configuracion.dart';
import 'package:panel_pendientes/domain/entities/conexion.dart';
import 'package:panel_pendientes/domain/entities/nuevo_pendiente.dart';
import 'package:panel_pendientes/domain/entities/panel.dart';
import 'package:panel_pendientes/domain/entities/pendiente.dart';
import 'package:panel_pendientes/domain/entities/persona.dart';
import 'package:panel_pendientes/domain/entities/plantilla.dart';
import 'package:panel_pendientes/domain/repositories/ajustes_repository.dart';
import 'package:panel_pendientes/domain/repositories/apariencia_repository.dart';
import 'package:panel_pendientes/domain/repositories/configuracion_repository.dart';
import 'package:panel_pendientes/domain/repositories/panel_repository.dart';
import 'package:panel_pendientes/domain/repositories/pendientes_escritura.dart';
import 'package:panel_pendientes/domain/repositories/personal_repository.dart';
import 'package:panel_pendientes/domain/repositories/plantillas_repository.dart';
import 'package:panel_pendientes/domain/usecases/actualizar_pendiente.dart';
import 'package:panel_pendientes/domain/usecases/agregar_pendiente.dart';
import 'package:panel_pendientes/domain/usecases/agregar_persona.dart';
import 'package:panel_pendientes/domain/usecases/alternar_paso.dart';
import 'package:panel_pendientes/domain/usecases/cambiar_estado.dart';
import 'package:panel_pendientes/domain/usecases/comentar_pendiente.dart';
import 'package:panel_pendientes/domain/usecases/obtener_panel.dart';
import 'package:panel_pendientes/domain/usecases/quitar_persona.dart';
import 'package:panel_pendientes/domain/usecases/reprogramar_pendiente.dart';
import 'package:panel_pendientes/presentation/state/panel_notifier.dart';
import 'package:panel_pendientes/presentation/widgets/editor_opciones.dart';
import 'package:provider/provider.dart';

import '../support/pendientes_de_prueba.dart';

/// Panel en memoria cuyas listas cambian al guardar, como el Apps Script.
class _Falso
    implements
        PanelRepository,
        PendientesEscritura,
        PersonalRepository,
        AjustesRepository,
        AparienciaRepository,
        PlantillasRepository,
        ConfiguracionRepository {
  OpcionesHoja listas = const OpcionesHoja(
    estados: ['No iniciada', 'En curso', 'Bloqueada', 'Completada'],
    prioridades: ['Alta', 'Medio', 'Bajo'],
    locales: ['IDV', 'AQUA'],
  );
  List<Renombre> ultimosRenombres = const [];

  @override
  Future<Panel> obtenerPanel() async => Panel(
        pendientes: [pendienteDe('Pagar luz', prioridad: 'Medio'), pendienteDe('Montaje', prioridad: 'Medio')],
        configuracion: Configuracion({'EQUIPO DINAMITA': listas}, listas: listas),
      );

  /// Simula el Apps Script anterior, que no conoce la acción.
  bool panelViejo = false;

  @override
  Future<int> guardarListas(OpcionesHoja nuevas, {List<Renombre> renombres = const []}) async {
    if (panelViejo) throw const AppException('Acción no válida.');
    listas = nuevas;
    ultimosRenombres = renombres;
    return 0;
  }

  @override
  Future<AvisosCorreo> leerAvisos() async => const AvisosCorreo(correos: {});
  @override
  Future<AvisosCorreo> guardarAvisos(AvisosCorreo avisos) async => avisos;
  @override
  Future<int> enviarResumenSemanal() async => 0;
  @override
  Future<Pendiente?> actualizar(String tarea, CambiosPendiente c, Persona actor) async => null;
  @override
  Future<Pendiente?> agregar(NuevoPendiente nuevo, Persona actor) async => null;
  @override
  Future<Pendiente?> comentar(String tarea, String texto, Persona autor) async => null;
  @override
  Future<Map<String, String>> actualizarVarios(Map<String, CambiosPendiente> cambios, Persona actor) async => const {};
  @override
  Future<List<Persona>> agregarPersona(String nombre, {String correo = ''}) async => const [];
  @override
  Future<List<Persona>> quitarPersona(String nombre) async => const [];
  @override
  Conexion? leerConexion() => const Conexion(url: 'https://x/exec', token: 't');
  @override
  bool get usaIntermediario => false;
  @override
  Future<String?> leerClave() async => null;
  @override
  Future<void> guardarClave(String clave) async {}
  @override
  Future<void> olvidarClave() async {}
  @override
  Future<Persona?> leerYo() async => Persona.mateo;
  @override
  Future<void> guardarYo(Persona yo) async {}
  @override
  Future<void> olvidarYo() async {}
  @override
  Future<bool> leerCompacto() async => false;
  @override
  Future<void> guardarCompacto(bool compacto) async {}
  @override
  Future<List<Plantilla>> leer() async => const [];
  @override
  Future<void> guardar(List<Plantilla> plantillas) async {}
}

Future<_Falso> _montar(WidgetTester tester) async {
  tester.view.physicalSize = const Size(700, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = _Falso();
  final notifier = PanelNotifier(
    obtenerPanel: ObtenerPanel(repo),
    agregarPendiente: AgregarPendiente(repo),
    cambiarEstado: CambiarEstado(repo),
    reprogramar: ReprogramarPendiente(repo),
    alternarPaso: AlternarPaso(repo),
    comentar: ComentarPendiente(repo),
    agregarPersona: AgregarPersona(repo),
    quitarPersona: QuitarPersona(repo),
    ajustes: repo,
    actualizar: ActualizarPendiente(repo),
    plantillas: repo,
    apariencia: repo,
    configuracion: repo,
  );
  await notifier.cargar();
  await tester.pumpWidget(ChangeNotifierProvider.value(
    value: notifier,
    child: const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: EditorOpciones()))),
  ));
  await tester.pumpAndSettle();
  return repo;
}

Finder _fila(String valor) => find.ancestor(of: find.text(valor), matching: find.byType(Row)).first;

void main() {
  testWidgets('renombrar una opción manda el cambio para sus pendientes', (tester) async {
    final repo = await _montar(tester);
    // «Medio» lo usan los dos pendientes.
    expect(find.descendant(of: _fila('Medio'), matching: find.text('2')), findsOneWidget);
    await tester.tap(find.descendant(of: _fila('Medio'), matching: find.byTooltip('Cambiar nombre')));
    await tester.pumpAndSettle();
    expect(find.text('Cambiar nombre (se cambia en 2 pendientes)'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Media');
    await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await tester.pumpAndSettle();
    expect(repo.listas.prioridades, ['Alta', 'Media', 'Bajo']); // mismo lugar
    expect(repo.ultimosRenombres.single.tipo, TipoOpcion.prioridades);
    expect(repo.ultimosRenombres.single.de, 'Medio');
    expect(repo.ultimosRenombres.single.a, 'Media');
    expect(find.text('Media'), findsOneWidget);
  });

  testWidgets('agregar y quitar (con confirmación)', (tester) async {
    final repo = await _montar(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Nuevo local (ej.: EVE6 (COSTA))'), 'LDU');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(repo.listas.locales, ['IDV', 'AQUA', 'LDU']);

    await tester.tap(find.descendant(of: _fila('AQUA'), matching: find.byTooltip('Quitar')));
    await tester.pumpAndSettle();
    expect(find.text('¿Quitar «AQUA»?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Quitar'));
    await tester.pumpAndSettle();
    expect(repo.listas.locales, ['IDV', 'LDU']);
  });

  testWidgets('no deja repetir nombres ni usar comas', (tester) async {
    final repo = await _montar(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Nueva prioridad (ej.: Urgente)'), 'alta');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('«alta» ya existe.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Nueva prioridad (ej.: Urgente)'), 'A, B');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('No puede llevar comas ni empezar con = + - @.'), findsOneWidget);
    expect(repo.listas.prioridades, ['Alta', 'Medio', 'Bajo']);
  });

  testWidgets('los estados que usa el panel tienen candado: no se renombran ni se quitan', (tester) async {
    await _montar(tester);
    for (final e in ['No iniciada', 'Bloqueada', 'Completada']) {
      expect(find.descendant(of: _fila(e), matching: find.byIcon(Icons.lock_outline_rounded)), findsOneWidget);
      expect(find.descendant(of: _fila(e), matching: find.byTooltip('Quitar')), findsNothing);
    }
    expect(find.descendant(of: _fila('En curso'), matching: find.byTooltip('Quitar')), findsOneWidget);
  });

  testWidgets('con el Apps Script anterior avisa que hay que actualizarlo (y no cambia nada)', (tester) async {
    final repo = await _montar(tester);
    repo.panelViejo = true;
    await tester.tap(find.descendant(of: _fila('En curso'), matching: find.byTooltip('Cambiar nombre')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'EN CURSO');
    await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await tester.pump();
    await tester.pump();
    expect(
        find.descendant(of: find.byType(SnackBar), matching: find.textContaining('pega la nueva versión de code.gs')),
        findsOneWidget);
    expect(repo.listas.estados, contains('En curso'));
  });
}
