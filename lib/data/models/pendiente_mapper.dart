import '../../core/utils/fechas.dart';
import '../../domain/entities/checklist_item.dart';
import '../../domain/entities/comentario.dart';
import '../../domain/entities/configuracion.dart';
import '../../domain/entities/panel.dart';
import '../../domain/entities/pendiente.dart';

List<String> _textos(Object? valor) =>
    (valor is List) ? valor.map((e) => e.toString()).toList() : const [];

/// Convierte el JSON que devuelve la acción "leer" en entidades de dominio.
class PendienteMapper {
  const PendienteMapper._();

  static Pendiente pendiente(Map<String, dynamic> j) {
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
    return Pendiente(
      tarea: '${j['tarea'] ?? ''}',
      estado: '${j['estado'] ?? ''}',
      responsables: _textos(j['responsables']),
      prioridad: '${j['prioridad'] ?? ''}',
      local: '${j['local'] ?? ''}',
      fecha: parsearFechaIso('${j['fecha'] ?? ''}'),
      hora: '${j['hora'] ?? ''}',
      horaFin: '${j['horaFin'] ?? ''}',
      notas: '${j['notas'] ?? ''}',
      hoja: '${j['hoja'] ?? ''}',
      checklist: checklist,
      etiquetas: _textos(j['etiquetas']),
      comentarios: comentarios,
    );
  }

  static Configuracion configuracion(Map<String, dynamic> j) {
    final hojas = <String, OpcionesHoja>{};
    j.forEach((nombre, valor) {
      if (valor is Map) {
        hojas[nombre] = OpcionesHoja(
          estados: _textos(valor['estados']),
          prioridades: _textos(valor['prioridades']),
          locales: _textos(valor['locales']),
        );
      }
    });
    return Configuracion(hojas);
  }

  static Panel panel(Map<String, dynamic> j) {
    final lista = (j['tareas'] is List) ? j['tareas'] as List : const [];
    return Panel(
      pendientes: lista.whereType<Map>().map((m) => pendiente(Map<String, dynamic>.from(m))).toList(),
      configuracion: configuracion(Map<String, dynamic>.from((j['config'] as Map?) ?? const {})),
    );
  }
}
