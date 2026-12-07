import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:panel_pendientes/core/utils/fechas.dart';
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
import 'package:panel_pendientes/presentation/pages/calendario_page.dart';
import 'package:panel_pendientes/presentation/state/panel_notifier.dart';
import 'package:provider/provider.dart';

/// Panel en memoria que anota los cambios de fecha.
class _Falso
    implements
        PanelRepository,
        PendientesEscritura,
        PersonalRepository,
        AjustesRepository,
        AparienciaRepository,
        PlantillasRepository {
  _Falso(this.pendientes);

  List<Pendiente> pendientes;
  final cambios = <String, DateTime?>{};

  @override
  Future<Panel> obtenerPanel() async => Panel(
        pendientes: pendientes,
        configuracion:
            const Configuracion(listas: OpcionesHoja(estados: ['En proceso'], prioridades: ['Medio'], locales: [])),
      );

  @override
  Future<Pendiente?> actualizar(String tarea, CambiosPendiente c, Persona actor) async {
    cambios[tarea] = c.fecha;
    pendientes = [for (final p in pendientes) p.tarea == tarea ? p.copyWith(fecha: c.fecha) : p];
    return null;
  }

  @override
  Future<Pendiente?> agregar(NuevoPendiente nuevo, Persona actor) async => null;
  @override
  Future<Pendiente?> comentar(String tarea, String texto, Persona autor) async => null;
  @override
  Future<Map<String, String>> actualizarVarios(Map<String, CambiosPendiente> cambios, Persona actor) async {
    for (final e in cambios.entries) {
      await actualizar(e.key, e.value, actor);
    }
    return const {};
  }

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

Pendiente _pendiente(String tarea, DateTime fecha) => Pendiente(
      tarea: tarea,
      estado: 'En proceso',
      responsables: const ['Mateo'],
      prioridad: 'Medio',
      local: '',
      fecha: fecha,
      hora: '',
      horaFin: '',
      notas: '',
      grupo: 'Mateo',
      involucradas: const ['Mateo'],
    );

Future<_Falso> _montar(WidgetTester tester, Size tamano) async {
  await initializeDateFormatting('es_ES');
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final hoy = soloDia(DateTime.now());
  final repo = _Falso([_pendiente('Llamar al DJ', hoy)]);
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
  );
  await notifier.cargar();
  await tester.pumpWidget(ChangeNotifierProvider.value(
    value: notifier,
    child: const MaterialApp(
      locale: Locale('es', 'ES'),
      supportedLocales: [Locale('es', 'ES')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(body: CalendarioPage()),
    ),
  ));
  await tester.pumpAndSettle();
  return repo;
}

/// Otro día del mismo mes que hoy (para que su celda esté a la vista).
DateTime _otroDia() {
  final hoy = soloDia(DateTime.now());
  final manana = hoy.add(const Duration(days: 1));
  return manana.month == hoy.month ? manana : hoy.subtract(const Duration(days: 1));
}

void main() {
  testWidgets('en escritorio se arrastra el evento a otro día', (tester) async {
    final repo = await _montar(tester, const Size(1500, 1100));
    final destino = _otroDia();
    // El evento aparece en la celda de hoy y en la agenda: se toma el de la celda.
    final evento = find.descendant(
      of: find.byKey(ValueKey('celda-${fechaIso(soloDia(DateTime.now()))}')),
      matching: find.textContaining('Llamar al DJ'),
    );
    expect(evento, findsOneWidget);
    final gesto = await tester.startGesture(tester.getCenter(evento), kind: PointerDeviceKind.mouse);
    await tester.pump();
    await gesto.moveTo(tester.getCenter(find.byKey(ValueKey('celda-${fechaIso(destino)}'))),
        timeStamp: const Duration(milliseconds: 50));
    await tester.pump();
    await gesto.moveBy(const Offset(2, 2));
    await tester.pump();
    await gesto.up();
    await tester.pumpAndSettle();
    expect(repo.cambios['Llamar al DJ'], destino);
    expect(find.text('Deshacer'), findsOneWidget);
    expect(find.text('Aceptar'), findsOneWidget);
  });

  testWidgets('en el teléfono se mantiene pulsado en la agenda y se suelta en otro día', (tester) async {
    final repo = await _montar(tester, const Size(400, 900));
    final destino = _otroDia();
    final item = find.textContaining('Llamar al DJ');
    expect(item, findsOneWidget);
    final gesto = await tester.startGesture(tester.getCenter(item));
    await tester.pump(const Duration(milliseconds: 700)); // pulsación larga
    await gesto.moveTo(tester.getCenter(find.byKey(ValueKey('celda-${fechaIso(destino)}'))));
    await tester.pump();
    await gesto.moveBy(const Offset(1, 1));
    await tester.pump();
    await gesto.up();
    await tester.pumpAndSettle();
    expect(repo.cambios['Llamar al DJ'], destino);
  });

  testWidgets('en el teléfono, tocar un día del mes abre sus pendientes y se puede pasar al siguiente', (tester) async {
    await _montar(tester, const Size(400, 900));
    final hoy = soloDia(DateTime.now());
    await tester.tap(find.byKey(ValueKey('celda-${fechaIso(hoy)}')));
    await tester.pumpAndSettle();
    final hoja = find.byType(BottomSheet);
    expect(hoja, findsOneWidget);
    expect(find.descendant(of: hoja, matching: find.text('Llamar al DJ')), findsOneWidget);
    // En la hoja no se ofrece arrastrar (el calendario queda tapado).
    expect(find.descendant(of: hoja, matching: find.textContaining('arrastra')), findsNothing);

    await tester.tap(find.byTooltip('Día siguiente'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: hoja, matching: find.text('Nada para este día')), findsOneWidget);
    await tester.tap(find.byTooltip('Día anterior'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: hoja, matching: find.text('Llamar al DJ')), findsOneWidget);
  });

  testWidgets('en escritorio, tocar un día no abre la hoja (la agenda ya está al lado)', (tester) async {
    await _montar(tester, const Size(1500, 1100));
    await tester.tap(find.byKey(ValueKey('celda-${fechaIso(_otroDia())}')));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
  });
}
