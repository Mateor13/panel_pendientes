import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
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
import 'package:panel_pendientes/presentation/pages/detalle_page.dart';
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
  final ultimos = <CambiosPendiente>[];

  @override
  Future<Panel> obtenerPanel() async => Panel(
        pendientes: pendientes,
        configuracion: const Configuracion({
          'MATEO': OpcionesHoja(estados: ['En proceso'], prioridades: ['Medio'], locales: ['IDV', 'AQUA', 'LDU']),
          'EQUIPO DINAMITA':
              OpcionesHoja(estados: ['En proceso'], prioridades: ['Medio'], locales: ['IDV', 'AQUA', 'LDU']),
        }),
      );

  @override
  Future<Pendiente?> actualizar(String tarea, CambiosPendiente c, Persona actor) async {
    cambios[tarea] = c.fecha;
    ultimos.add(c);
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

Pendiente _pendiente(String tarea) => const Pendiente(
      tarea: 'Montaje',
      estado: 'En proceso',
      responsables: ['Mateo'],
      prioridad: 'Medio',
      local: 'IDV, AQUA',
      fecha: null,
      hora: '',
      horaFin: '',
      notas: '',
      hoja: 'MATEO',
      grupo: 'Mateo',
      involucradas: ['Mateo'],
    );

void main() {
  testWidgets('el detalle muestra varios locales, permite cambiarlos y crear pasos de checklist', (tester) async {
    await initializeDateFormatting('es_ES');
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _Falso([_pendiente('Montaje')]);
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
      child: MaterialApp(
        locale: const Locale('es', 'ES'),
        supportedLocales: const [Locale('es', 'ES')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const DetallePage(tarea: 'Montaje'),
      ),
    ));
    await tester.pumpAndSettle();

    // Dos locales, cada uno por separado.
    expect(find.text('IDV'), findsOneWidget);
    expect(find.text('AQUA'), findsOneWidget);

    // Checklist vacía: se agrega un paso.
    await tester.enterText(find.widgetWithText(TextField, 'Agregar un paso…'), 'Comprar luces');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(repo.ultimos.last.checklist!.single.texto, 'Comprar luces');
    expect(find.text('Comprar luces'), findsOneWidget);

    // Cambiar locales: se quita AQUA y se agrega LDU.
    await tester.tap(find.text('Locales'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'AQUA'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilterChip, 'LDU'));
    await tester.pump();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(repo.ultimos.last.locales, ['IDV', 'LDU']);
    expect(find.text('LDU'), findsOneWidget);

    // Notas: aunque esté vacía se puede añadir.
    await tester.tap(find.text('Toca para añadir una nota.'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Llevar extensiones');
    await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await tester.pumpAndSettle();
    expect(repo.ultimos.last.notas, 'Llevar extensiones');
    expect(find.text('Llevar extensiones'), findsOneWidget);

    // Renombrar: la página sigue mostrando el pendiente con su nombre nuevo.
    await tester.tap(find.text('Montaje'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Montaje escenario');
    await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await tester.pumpAndSettle();
    expect(repo.ultimos.last.tarea, 'Montaje escenario');
    expect(find.text('Montaje escenario'), findsOneWidget);
    expect(find.text('Este pendiente ya no existe'), findsNothing);
  });
}
