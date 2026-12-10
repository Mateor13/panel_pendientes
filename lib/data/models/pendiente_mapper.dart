import '../../core/utils/fechas.dart';
import '../../domain/entities/avisos_correo.dart';
import '../../domain/entities/bloqueo.dart';
import '../../domain/entities/checklist_item.dart';
import '../../domain/entities/comentario.dart';
import '../../domain/entities/configuracion.dart';
import '../../domain/entities/panel.dart';
import '../../domain/entities/persona.dart';
import '../../domain/entities/personal.dart';
import '../../domain/entities/pendiente.dart';

List<String> _textos(Object? valor) => (valor is List) ? valor.map((e) => e.toString()).toList() : const [];

/// Convierte el JSON que devuelve la acción "leer" en entidades de dominio.
class PendienteMapper {
  const PendienteMapper._();

  static Pendiente pendiente(Map<String, dynamic> j, [Personal personal = Personal.base]) {
    final checklist = (j['checklist'] is List)
        ? (j['checklist'] as List)
            .whereType<Map>()
            .map((m) => ChecklistItem(texto: '${m['t'] ?? ''}', hecho: m['ok'] == true))
            .toList()
        : <ChecklistItem>[];
    final comentarios = (j['comentarios'] is List)
        ? (j['comentarios'] as List)
            .whereType<Map>()
            .map((m) => Comentario(autor: '${m['u'] ?? ''}', texto: '${m['t'] ?? ''}', fecha: '${m['f'] ?? ''}'))
            .toList()
        : <Comentario>[];
    final responsables = _textos(j['responsables']);
    return Pendiente(
      tarea: '${j['tarea'] ?? ''}',
      estado: '${j['estado'] ?? ''}',
      responsables: responsables,
      prioridad: '${j['prioridad'] ?? ''}',
      local: '${j['local'] ?? ''}',
      fecha: parsearFechaIso('${j['fecha'] ?? ''}'),
      hora: '${j['hora'] ?? ''}',
      horaFin: '${j['horaFin'] ?? ''}',
      notas: '${j['notas'] ?? ''}',
      grupo: personal.grupoDe(responsables),
      involucradas: personal.involucradas(responsables).map((p) => p.nombre).toList(),
      checklist: checklist,
      etiquetas: _textos(j['etiquetas']),
      comentarios: comentarios,
      ultimoCambio: parsearFechaIso('${j['ultimoCambio'] ?? ''}'),
      bloqueo: _bloqueo(j['bloqueo']),
      avisos: [
        if (j['avisos'] is List)
          for (final m in j['avisos'] as List)
            if (m is num && m > 0) Duration(minutes: m.toInt()),
      ],
    );
  }

  static Bloqueo? _bloqueo(Object? crudo) {
    if (crudo is! Map) return null;
    return Bloqueo(motivo: '${crudo['m'] ?? ''}', quien: '${crudo['q'] ?? ''}', dependeDe: '${crudo['d'] ?? ''}');
  }

  static OpcionesHoja _opciones(Map valor) => OpcionesHoja(
        estados: _textos(valor['estados']),
        prioridades: _textos(valor['prioridades']),
        locales: _textos(valor['locales']),
      );

  /// [listas]: las listas editables en su orden; [protegidas]: estados que no se tocan.
  /// Un Apps Script anterior no manda "listas": entonces se usa la primera de [config] (la del equipo si está).
  static Configuracion configuracion(Map<String, dynamic> config, [Object? listas, Object? protegidas]) {
    final anterior = config['EQUIPO DINAMITA'] ?? (config.isEmpty ? null : config.values.first);
    final fuente = listas is Map ? listas : anterior;
    final fijos = _textos(protegidas);
    return Configuracion(
      listas: fuente is Map ? _opciones(fuente) : OpcionesHoja.vacias,
      protegidas: fijos.isEmpty ? Configuracion.estadosProtegidos : fijos,
    );
  }

  /// Ajustes de correo tal como los guarda el panel (día 0 = domingo … 6 = sábado).
  static AvisosCorreo avisos(Map<String, dynamic> j) {
    final a = (j['ajustes'] is Map) ? Map<String, dynamic>.from(j['ajustes'] as Map) : const <String, dynamic>{};
    final correos = <String, String>{};
    if (a['correos'] is Map) (a['correos'] as Map).forEach((k, v) => correos['$k'] = '${v ?? ''}');
    for (final n in _textos(j['personal'])) {
      correos.putIfAbsent(n, () => '');
    }
    int entero(Object? v, int defecto) => v is num ? v.toInt() : int.tryParse('$v') ?? defecto;
    final dia = entero(a['dia'], 1).clamp(0, 6);
    return AvisosCorreo(
      correos: correos,
      semanal: a['semanal'] == true,
      dia: dia == 0 ? DateTime.sunday : dia,
      horaSemanal: entero(a['horaSemanal'], 7).clamp(0, 23),
    );
  }

  static Map<String, dynamic> avisosAJson(AvisosCorreo a) => {
        'correos': {for (final e in a.correos.entries) e.key: e.value.trim()},
        'semanal': a.semanal,
        'dia': a.dia % 7,
        'horaSemanal': a.horaSemanal,
      };

  /// Lista de personal; si el panel no la manda (versión antigua), Mateo y Joss.
  static Personal personal(Object? crudo) {
    final nombres = _textos(crudo).where((n) => n.trim().isNotEmpty).toList();
    return nombres.isEmpty ? Personal.base : Personal(nombres.map(Persona.new).toList());
  }

  static Panel panel(Map<String, dynamic> j, {bool desdeCache = false}) {
    final personal = PendienteMapper.personal(j['personal']);
    final lista = (j['tareas'] is List) ? j['tareas'] as List : const [];
    return Panel(
      pendientes: lista.whereType<Map>().map((m) => pendiente(Map<String, dynamic>.from(m), personal)).toList(),
      configuracion:
          configuracion(Map<String, dynamic>.from((j['config'] as Map?) ?? const {}), j['listas'], j['protegidas']),
      personal: personal,
      desdeCache: desdeCache,
    );
  }
}
