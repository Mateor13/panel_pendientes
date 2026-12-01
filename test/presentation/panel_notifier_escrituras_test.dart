import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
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
import 'package:panel_pendientes/presentation/state/panel_notifier.dart';

import '../support/pendientes_de_prueba.dart';

/// Panel falso: cada escritura queda pendiente hasta que la prueba la completa, como un servidor lento.
class _Lento
    implements
        PanelRepository,
        PendientesEscritura,
        PersonalRepository,
        AjustesRepository,
        AparienciaRepository,
        PlantillasRepository {
  int lecturas = 0;
  final enviados = <String>[];
  final enEspera = <Completer<Pendiente?>>[];

  /// Respuesta del servidor para la próxima escritura (null = Apps Script anterior, sin pendiente).
  Pendiente? Function(String tarea)? responder;

  @override
  Future<Panel> obtenerPanel() async {
    lecturas++;
    return Panel(
      pendientes: [pendienteDe('Pagar luz'), pendienteDe('Montaje')],
      configuracion: const Configuracion({
        'MATEO': OpcionesHoja(
            estados: ['No iniciada', 'En curso', 'Completada'], prioridades: ['Alta', 'Medio'], locales: []),
      }),
    );
  }

  Future<Pendiente?> _esperar(String que, String tarea) {
    enviados.add(que);
    final c = Completer<Pendiente?>();
    enEspera.add(c);
    return c.future;
  }

  @override
  Future<Pendiente?> actualizar(String tarea, CambiosPendiente c, Persona actor) =>
      _esperar('actualizar $tarea', tarea);
  @override
  Future<Pendiente?> agregar(NuevoPendiente nuevo, Persona actor) => _esperar('agregar ${nuevo.tarea}', nuevo.tarea);
  @override
  Future<Pendiente?> comentar(String tarea, String texto, Persona autor) => _esperar('comentar $tarea', tarea);
  @override
  Future<Map<String, String>> actualizarVarios(Map<String, CambiosPendiente> cambios, Persona actor) async {
    enviados.add('varios ${cambios.keys.join(',')}');
    return {'Montaje': 'No encontré esa tarea'};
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

Future<PanelNotifier> _notifier(_Lento repo) async {
  final n = PanelNotifier(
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
  await n.cargar();
  return n;
}

/// Deja correr las microtareas (la cola de escrituras encadena futuros).
Future<void> _vaciar() => Future<void>.delayed(Duration.zero);

void main() {
  test('crear un pendiente no vuelve a leer todo el panel si el servidor lo devuelve', () async {
    final repo = _Lento();
    final n = await _notifier(repo);
    final creando = n.agregar(const NuevoPendiente(
      tarea: 'Comprar luces',
      estado: 'No iniciada',
      prioridad: 'Medio',
      responsables: [Persona.mateo],
    ));
    await _vaciar();
    repo.enEspera.single.complete(pendienteDe('Comprar luces', prioridad: 'Alta'));
    expect(await creando, isTrue);
    expect(repo.lecturas, 1); // solo la carga inicial
    expect(n.actual('Comprar luces')!.prioridad, 'Alta');
  });

  test('con el Apps Script anterior (sin pendiente en la respuesta) sí recarga', () async {
    final repo = _Lento();
    final n = await _notifier(repo);
    final creando = n.agregar(const NuevoPendiente(
      tarea: 'Comprar luces',
      estado: 'No iniciada',
      prioridad: 'Medio',
      responsables: [Persona.mateo],
    ));
    await _vaciar();
    repo.enEspera.single.complete(null);
    await creando;
    expect(repo.lecturas, 2);
  });

  test('las escrituras salen en orden: la segunda espera a que termine la primera', () async {
    final repo = _Lento();
    final n = await _notifier(repo);
    final p = n.actual('Pagar luz')!;
    final renombrar = n.editar(p, const CambiosPendiente(tarea: 'Pagar la luz'));
    await _vaciar();
    final notas = n.editar(n.actual('Pagar la luz')!, const CambiosPendiente(notas: 'Antes del 5'));
    await _vaciar();
    expect(repo.enviados, ['actualizar Pagar luz']); // la segunda aún no salió
    expect(n.guardando, isTrue);
    expect(n.actual('Pagar la luz')!.notas, 'Antes del 5'); // pero ya se ve en pantalla

    repo.enEspera[0].complete(null);
    await renombrar;
    await _vaciar();
    expect(repo.enviados, ['actualizar Pagar luz', 'actualizar Pagar la luz']);
    repo.enEspera[1].complete(null);
    await notas;
    expect(n.guardando, isFalse);
  });

  test('la versión del servidor reemplaza a la local (p. ej. una tarea repetitiva reprogramada)', () async {
    final repo = _Lento();
    final n = await _notifier(repo);
    final cambio = n.cambiarEstado(n.actual('Pagar luz')!, 'Completada');
    await _vaciar();
    expect(n.actual('Pagar luz')!.estado, 'Completada');
    repo.enEspera.single.complete(pendienteDe('Pagar luz', estado: 'No iniciada', fecha: DateTime(2026, 12, 2)));
    await cambio;
    expect(n.actual('Pagar luz')!.estado, 'No iniciada');
    expect(n.actual('Pagar luz')!.fecha, DateTime(2026, 12, 2));
  });

  test('la edición en lote va en una sola petición y cuenta los fallos', () async {
    final repo = _Lento();
    final n = await _notifier(repo);
    n
      ..alternarSeleccion('Pagar luz')
      ..alternarSeleccion('Montaje');
    final resumen = await n.aplicarLote(const CambiosPendiente(prioridad: 'Alta'));
    expect(repo.enviados, ['varios Pagar luz,Montaje']);
    expect(resumen, '1 actualizados, 1 con error.');
  });
}
