import 'dart:convert';

import '../../core/errors/app_exception.dart';
import '../../core/utils/fechas.dart';
import '../../domain/entities/cambios_pendiente.dart';
import '../../domain/entities/nuevo_pendiente.dart';
import '../../domain/entities/panel.dart';
import '../../domain/entities/persona.dart';
import '../../domain/repositories/panel_cache.dart';
import '../../domain/repositories/panel_repository.dart';
import '../../domain/repositories/pendientes_escritura.dart';
import '../../domain/repositories/personal_repository.dart';
import '../datasources/panel_remote_datasource.dart';
import '../models/pendiente_mapper.dart';

class PanelRepositoryImpl implements PanelRepository, PendientesEscritura, PersonalRepository {
  PanelRepositoryImpl(this._remoto, [this._cache]);

  final PanelRemoteDataSource _remoto;
  final PanelCache? _cache;

  /// Lee el panel. Si no hay conexión y hay una copia guardada, devuelve esa copia (marcada como tal).
  @override
  Future<Panel> obtenerPanel() async {
    try {
      final json = await _remoto.leer();
      final panel = PendienteMapper.panel(json);
      try {
        await _cache?.guardarPanel(jsonEncode(json));
      } on Object {
        // No poder guardar la copia no debe impedir ver el panel.
      }
      return panel;
    } on AppException {
      final copia = await _leerCopia();
      if (copia == null) rethrow;
      return copia;
    }
  }

  Future<Panel?> _leerCopia() async {
    try {
      final crudo = await _cache?.leerPanel();
      if (crudo == null) return null;
      return PendienteMapper.panel(Map<String, dynamic>.from(jsonDecode(crudo) as Map), desdeCache: true);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> agregar(NuevoPendiente nuevo, Persona actor) => _remoto.agregar({
        'tarea': nuevo.tarea.trim(),
        'estado': nuevo.estado,
        'prioridad': nuevo.prioridad,
        'responsables': nuevo.responsables.map((p) => p.nombre).toList(),
        'locales': nuevo.locales,
        'fecha': nuevo.fecha == null ? '' : fechaIso(nuevo.fecha!),
        'hora': nuevo.hora,
        'notas': nuevo.notas,
        if (nuevo.pasos.isNotEmpty) 'checklist': nuevo.pasos.map((t) => {'t': t, 'ok': false}).toList(),
        if (nuevo.etiquetas.isNotEmpty) 'etiquetas': nuevo.etiquetas,
        'actor': actor.nombre,
      });

  @override
  Future<void> actualizar(String tarea, CambiosPendiente cambios, Persona actor) {
    final c = <String, dynamic>{};
    if (cambios.estado != null) c['estado'] = cambios.estado;
    if (cambios.fecha != null) c['fecha'] = fechaIso(cambios.fecha!);
    if (cambios.hora != null) c['hora'] = cambios.hora;
    if (cambios.prioridad != null) c['prioridad'] = cambios.prioridad;
    if (cambios.responsables != null) c['responsables'] = cambios.responsables!.map((p) => p.nombre).toList();
    if (cambios.locales != null) c['locales'] = cambios.locales;
    if (cambios.checklist != null) {
      c['checklist'] = cambios.checklist!.map((p) => {'t': p.texto, 'ok': p.hecho}).toList();
    }
    return _remoto.actualizar({'original': tarea, 'actor': actor.nombre, 'cambios': c});
  }

  @override
  Future<void> comentar(String tarea, String texto, Persona autor) =>
      _remoto.comentar({'tarea': tarea, 'autor': autor.nombre, 'texto': texto});

  @override
  Future<List<Persona>> agregarPersona(String nombre, {String correo = ''}) async =>
      (await _remoto.agregarPersona({'nombre': nombre, 'correo': correo})).map(Persona.new).toList();

  @override
  Future<List<Persona>> quitarPersona(String nombre) async =>
      (await _remoto.quitarPersona(nombre)).map(Persona.new).toList();
}
