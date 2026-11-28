import '../../core/utils/fechas.dart';
import '../../domain/entities/cambios_pendiente.dart';
import '../../domain/entities/configuracion.dart';
import '../../domain/entities/nuevo_pendiente.dart';
import '../../domain/entities/panel.dart';
import '../../domain/entities/persona.dart';
import '../../domain/repositories/panel_repository.dart';
import '../../domain/repositories/pendientes_escritura.dart';
import '../datasources/panel_remote_datasource.dart';
import '../models/pendiente_mapper.dart';

class PanelRepositoryImpl implements PanelRepository, PendientesEscritura {
  PanelRepositoryImpl(this._remoto);

  final PanelRemoteDataSource _remoto;

  @override
  Future<Panel> obtenerPanel() async => PendienteMapper.panel(await _remoto.leer());

  /// Misma regla que el panel web: juntos van a la hoja de equipo.
  static String hojaPara(List<Persona> responsables) {
    final m = responsables.contains(Persona.mateo);
    final j = responsables.contains(Persona.joss);
    if (m && j) return Configuracion.hojaEquipo;
    return j ? 'JOSS' : 'MATEO';
  }

  @override
  Future<void> agregar(NuevoPendiente nuevo, Persona actor) => _remoto.agregar({
        'hoja': hojaPara(nuevo.responsables),
        'tarea': nuevo.tarea.trim(),
        'estado': nuevo.estado,
        'prioridad': nuevo.prioridad,
        'responsables': nuevo.responsables.map((p) => p.nombre).toList(),
        'locales': nuevo.locales,
        'fecha': nuevo.fecha == null ? '' : fechaIso(nuevo.fecha!),
        'hora': nuevo.hora,
        'notas': nuevo.notas,
        'actor': actor.nombre,
      });

  @override
  Future<void> actualizar(String tarea, CambiosPendiente cambios, Persona actor) {
    final c = <String, dynamic>{};
    if (cambios.estado != null) c['estado'] = cambios.estado;
    if (cambios.fecha != null) c['fecha'] = fechaIso(cambios.fecha!);
    if (cambios.hora != null) c['hora'] = cambios.hora;
    if (cambios.checklist != null) {
      c['checklist'] = cambios.checklist!.map((p) => {'t': p.texto, 'ok': p.hecho}).toList();
    }
    return _remoto.actualizar({'original': tarea, 'actor': actor.nombre, 'cambios': c});
  }

  @override
  Future<void> comentar(String tarea, String texto, Persona autor) =>
      _remoto.comentar({'tarea': tarea, 'autor': autor.nombre, 'texto': texto});
}
