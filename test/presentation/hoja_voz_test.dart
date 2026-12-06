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
import 'package:panel_pendientes/domain/entities/personal.dart';
import 'package:panel_pendientes/domain/entities/plantilla.dart';
import 'package:panel_pendientes/domain/repositories/ajustes_repository.dart';
import 'package:panel_pendientes/domain/repositories/apariencia_repository.dart';
import 'package:panel_pendientes/domain/repositories/panel_repository.dart';
import 'package:panel_pendientes/domain/repositories/pendientes_escritura.dart';
import 'package:panel_pendientes/domain/repositories/personal_repository.dart';
import 'package:panel_pendientes/domain/repositories/plantillas_repository.dart';
import 'package:panel_pendientes/domain/repositories/reconocimiento_voz.dart';
import 'package:panel_pendientes/domain/usecases/actualizar_pendiente.dart';
import 'package:panel_pendientes/domain/usecases/agregar_pendiente.dart';
import 'package:panel_pendientes/domain/usecases/agregar_persona.dart';
import 'package:panel_pendientes/domain/usecases/alternar_paso.dart';
import 'package:panel_pendientes/domain/usecases/cambiar_estado.dart';
import 'package:panel_pendientes/domain/usecases/comentar_pendiente.dart';
import 'package:panel_pendientes/domain/usecases/obtener_panel.dart';
import 'package:panel_pendientes/domain/usecases/quitar_persona.dart';
import 'package:panel_pendientes/domain/usecases/reprogramar_pendiente.dart';
import 'package:panel_pendientes/presentation/state/ajustes_notifier.dart';
import 'package:panel_pendientes/presentation/state/panel_notifier.dart';
import 'package:panel_pendientes/presentation/widgets/hoja_voz.dart';
import 'package:provider/provider.dart';

/// Micrófono falso: "dicta" una frase en cuanto empieza a escuchar.
class _VozFalsa implements ReconocimientoVoz {
  _VozFalsa(this.frase, {this.disponible = true, this.error});

  final String frase;
  final bool disponible;
  final String? error;

  @override
  Future<bool> preparar() async => disponible;

  @override
  Future<void> escuchar({
    required void Function(String texto, bool definitivo) alTexto,
    void Function(double nivel)? alNivel,
    void Function()? alTerminar,
    void Function(String mensaje)? alError,
  }) async {
    if (error != null) alError?.call(error!);
    if (frase.isNotEmpty) alTexto(frase, true);
    alTerminar?.call();
  }

  @override
  Future<void> detener() async {}
}

class _Falso
    implements
        PanelRepository,
        PendientesEscritura,
        PersonalRepository,
        AjustesRepository,
        AparienciaRepository,
        PlantillasRepository {
  @override
  Future<Panel> obtenerPanel() async => const Panel(
        pendientes: [],
        personal: Personal([Persona.mateo, Persona.joss]),
        configuracion:
            Configuracion(listas: OpcionesHoja(estados: ['No iniciada'], prioridades: ['Alta', 'Medio'], locales: [])),
      );
  @override
  Future<Pendiente?> actualizar(String tarea, CambiosPendiente c, Persona actor) async => null;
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

Future<void> _montar(WidgetTester tester, ReconocimientoVoz voz) async {
  await initializeDateFormatting('es_ES');
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = _Falso();
  final panel = PanelNotifier(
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
  await panel.cargar();
  await tester.pumpWidget(MultiProvider(
    providers: [
      Provider<ReconocimientoVoz>.value(value: voz),
      ChangeNotifierProvider(create: (_) => AjustesNotifier(repo)..cargar()),
      ChangeNotifierProvider.value(value: panel),
    ],
    child: MaterialApp(
      locale: const Locale('es', 'ES'),
      supportedLocales: const [Locale('es', 'ES')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(child: TextButton(onPressed: () => agendarPorVoz(context), child: const Text('voz'))),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('voz'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('muestra lo que entendió y abre el formulario relleno', (tester) async {
    await _montar(tester, _VozFalsa('Llamar al DJ mañana a las 5 de la tarde para Joss, urgente'));
    expect(find.text('Llamar al DJ'), findsOneWidget);
    expect(find.text('Mañana'), findsOneWidget);
    expect(find.text('17:00'), findsOneWidget);
    expect(find.text('Urgente'), findsOneWidget);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Nuevo pendiente'), findsOneWidget); // no dice «(copia)»
    final titulo = tester.widget<EditableText>(find.byType(EditableText).first);
    expect(titulo.controller.text, 'Llamar al DJ');
    expect(find.text('Mañana'), findsOneWidget);
    expect(find.text('17:00'), findsOneWidget);
  });

  testWidgets('sin reconocimiento de voz se puede escribir la frase', (tester) async {
    await _montar(tester, _VozFalsa('', disponible: false));
    expect(find.textContaining('no está disponible'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'comprar globos el viernes');
    await tester.pump();
    expect(find.text('Comprar globos'), findsOneWidget);
  });

  testWidgets('si no se escuchó nada, dice por qué', (tester) async {
    await _montar(tester, _VozFalsa('', error: 'No te escuché bien. Toca el micrófono y vuelve a intentarlo.'));
    expect(find.text('No te escuché bien. Toca el micrófono y vuelve a intentarlo.'), findsOneWidget);
    expect(find.text('Continuar'), findsOneWidget);
  });
}
