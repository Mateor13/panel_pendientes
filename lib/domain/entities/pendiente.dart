import 'checklist_item.dart';
import 'comentario.dart';
import 'persona.dart';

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
  final List<ChecklistItem> checklist;
  final List<String> etiquetas;
  final List<Comentario> comentarios;

  bool get estaCompletada => estado.toLowerCase() == 'completada';
  bool get estaAbierta => estado.isNotEmpty && !estaCompletada;

  bool _incluye(String nombre) =>
      responsables.any((r) => r.toLowerCase().startsWith(nombre.toLowerCase()));

  /// Mateo y Joss juntos son "Compartidas"; si no aparece ninguno, manda la pestaña de origen.
  Grupo get grupo {
    final m = _incluye('mateo');
    final j = _incluye('joss');
    if (m && j) return Grupo.compartidas;
    if (m) return Grupo.mateo;
    if (j) return Grupo.joss;
    return hoja.toUpperCase() == 'JOSS' ? Grupo.joss : Grupo.mateo;
  }

  bool perteneceA(Persona persona) =>
      grupo == Grupo.compartidas ||
      (persona == Persona.mateo && grupo == Grupo.mateo) ||
      (persona == Persona.joss && grupo == Grupo.joss);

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
        checklist: checklist ?? this.checklist,
        etiquetas: etiquetas,
        comentarios: comentarios ?? this.comentarios,
      );
}
