import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/network/panel_api_client.dart';
import 'data/datasources/panel_remote_datasource.dart';
import 'data/repositories/actualizaciones_repository_impl.dart';
import 'data/repositories/ajustes_repository_impl.dart';
import 'data/repositories/fuente_enlaces_impl.dart';
import 'data/repositories/notificador_impl.dart';
import 'data/repositories/panel_repository_impl.dart';
import 'data/repositories/preferencias_locales.dart';
import 'data/repositories/reconocimiento_voz_impl.dart';
import 'domain/repositories/reconocimiento_voz.dart';
import 'domain/usecases/actualizar_pendiente.dart';
import 'domain/usecases/agregar_pendiente.dart';
import 'domain/usecases/agregar_persona.dart';
import 'domain/usecases/alternar_paso.dart';
import 'domain/usecases/cambiar_estado.dart';
import 'domain/usecases/comentar_pendiente.dart';
import 'domain/usecases/obtener_panel.dart';
import 'domain/usecases/quitar_persona.dart';
import 'domain/usecases/reprogramar_pendiente.dart';
import 'presentation/state/acciones_externas_notifier.dart';
import 'presentation/state/actualizacion_notifier.dart';
import 'presentation/state/ajustes_notifier.dart';
import 'presentation/state/panel_notifier.dart';
import 'presentation/state/recordatorios_notifier.dart';

/// Raíz de composición: aquí (y solo aquí) se eligen las implementaciones concretas.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_ES');

  final ajustesRepo = AjustesRepositoryImpl();
  final httpCliente = http.Client();
  final cliente = PanelApiClient(httpCliente, ajustesRepo);
  final local = PreferenciasLocales();
  final repo = PanelRepositoryImpl(PanelRemoteDataSourceImpl(cliente), local);

  runApp(
    MultiProvider(
      providers: [
        Provider<ReconocimientoVoz>(create: (_) => ReconocimientoVozImpl()),
        ChangeNotifierProvider(create: (_) => AjustesNotifier(ajustesRepo)..cargar()),
        ChangeNotifierProvider(create: (_) => AccionesExternasNotifier(FuenteEnlacesImpl())..iniciar()),
        ChangeNotifierProvider(create: (_) => RecordatoriosNotifier(NotificadorImpl(), local)..cargar()),
        ChangeNotifierProvider(
            create: (_) => ActualizacionNotifier(ActualizacionesRepositoryImpl(httpCliente))..iniciar()),
        ChangeNotifierProvider(
          create: (_) => PanelNotifier(
            obtenerPanel: ObtenerPanel(repo),
            agregarPendiente: AgregarPendiente(repo),
            cambiarEstado: CambiarEstado(repo),
            reprogramar: ReprogramarPendiente(repo),
            alternarPaso: AlternarPaso(repo),
            comentar: ComentarPendiente(repo),
            agregarPersona: AgregarPersona(repo),
            quitarPersona: QuitarPersona(repo),
            ajustes: ajustesRepo,
            actualizar: ActualizarPendiente(repo),
            plantillas: local,
            apariencia: local,
            configuracion: repo,
          ),
        ),
      ],
      child: const PanelApp(),
    ),
  );
}
