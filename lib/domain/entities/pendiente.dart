import 'checklist_item.dart';
import 'comentario.dart';

class Pendiente {
  const Pendiente({
    required this.tarea,
    required this.estado,
    required this.responsables,
    required this.prioridad,
    required this.local,
    required this.fecha,
    required this.hora,
    required this.horaFin,
    required this.notas,
    required this.hoja,
    required this.grupo,
    this.involucradas = const [],
    this.checklist = const [],
    this.etiquetas = const [],
    this.comentarios = const [],
  });

  final String tarea;
  final String estado;
  final List<String> responsables;
  final String prioridad;
  final String local;
  final DateTime? fecha;
  final String hora;
  final String horaFin;
  final String notas;

  /// Pestaña de la hoja de cálculo de la que viene (MATEO, JOSS, EQUIPO DINAMITA).
  final String hoja;

  /// Nombre de la persona dueña, o "Compartidas". Lo calcula el mapper con la lista de personal.
  final String grupo;

  /// Personas del personal que participan.
  final List<String> involucradas;
  final List<ChecklistItem> checklist;
  final List<String> etiquetas;
  final List<Comentario> comentarios;

  bool get estaCompletada => estado.toLowerCase() == 'completada';
  bool get estaAbierta => estado.isNotEmpty && !estaCompletada;

  bool get esCompartida => grupo == 'Compartidas';

  /// Una persona ve sus pendientes y las compartidas donde participa.
  bool perteneceA(String persona) =>
      grupo == persona || (esCompartida && involucradas.contains(persona));

  bool estaVencida(DateTime hoy) {
    final f = fecha;
    if (f == null || !estaAbierta) return false;
    return DateTime(f.year, f.month, f.day).isBefore(DateTime(hoy.year, hoy.month, hoy.day));
  }

  int get pasosHechos => checklist.where((p) => p.hecho).length;

  Pendiente copyWith({
    String? estado,
    DateTime? fecha,
    String? hora,
    List<ChecklistItem>? checklist,
    List<Comentario>? comentarios,
  }) =>
      Pendiente(
        tarea: tarea,
        estado: estado ?? this.estado,
        responsables: responsables,
        prioridad: prioridad,
        local: local,
        fecha: fecha ?? this.fecha,
        hora: hora ?? this.hora,
        horaFin: horaFin,
        notas: notas,
        hoja: hoja,
        grupo: grupo,
        involucradas: involucradas,
        checklist: checklist ?? this.checklist,
        etiquetas: etiquetas,
        comentarios: comentarios ?? this.comentarios,
      );
}
