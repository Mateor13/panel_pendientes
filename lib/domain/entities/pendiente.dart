import 'bloqueo.dart';
import 'checklist_item.dart';
import 'comentario.dart';

/// «IDV, AQUA» → ['IDV', 'AQUA'].
List<String> separarLocales(String local) => local.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

/// ['IDV', 'AQUA'] → «IDV, AQUA» (como se guarda en la hoja).
String unirLocales(List<String> locales) => locales.join(', ');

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
    required this.grupo,
    this.involucradas = const [],
    this.checklist = const [],
    this.etiquetas = const [],
    this.comentarios = const [],
    this.ultimoCambio,
    this.bloqueo,
    this.avisos = const [],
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

  /// Nombre de la persona dueña, o "Compartidas". Lo calcula el mapper con la lista de personal
  /// a partir de los responsables.
  final String grupo;

  /// Personas del personal que participan.
  final List<String> involucradas;
  final List<ChecklistItem> checklist;
  final List<String> etiquetas;
  final List<Comentario> comentarios;

  /// Día del último cambio del historial (null si no hay historial).
  final DateTime? ultimoCambio;
  final Bloqueo? bloqueo;

  /// Recordatorios propios: cuánto antes de su fecha y hora avisa el teléfono (vacío = el ajuste general).
  final List<Duration> avisos;

  /// Locales por separado: en la hoja varios van en la misma celda separados por comas («IDV, AQUA»).
  List<String> get locales => separarLocales(local);

  bool get estaCompletada => estado.toLowerCase() == 'completada';
  bool get estaAbierta => estado.isNotEmpty && !estaCompletada;

  bool get esCompartida => grupo == 'Compartidas';

  /// Una persona ve sus pendientes y las compartidas donde participa.
  bool perteneceA(String persona) => grupo == persona || (esCompartida && involucradas.contains(persona));

  static const diasParaEstancada = 7;

  /// Días desde el último cambio. null si no hay historial.
  int? diasSinCambio(DateTime hoy) {
    final u = ultimoCambio;
    if (u == null) return null;
    return DateTime(hoy.year, hoy.month, hoy.day).difference(DateTime(u.year, u.month, u.day)).inDays;
  }

  /// Abierta, ya empezada y sin cambios desde hace una semana o más.
  bool estaEstancada(DateTime hoy) {
    final d = diasSinCambio(hoy);
    return estaAbierta && estado.toLowerCase() != 'no iniciada' && d != null && d >= diasParaEstancada;
  }

  bool get estaBloqueada => estado.toLowerCase() == 'bloqueada';

  bool estaVencida(DateTime hoy) {
    final f = fecha;
    if (f == null || !estaAbierta) return false;
    return DateTime(f.year, f.month, f.day).isBefore(DateTime(hoy.year, hoy.month, hoy.day));
  }

  int get pasosHechos => checklist.where((p) => p.hecho).length;

  Pendiente copyWith({
    String? tarea,
    String? estado,
    List<String>? responsables,
    String? prioridad,
    String? local,
    DateTime? fecha,
    bool quitarFecha = false,
    String? hora,
    String? horaFin,
    String? notas,
    String? grupo,
    List<String>? involucradas,
    List<ChecklistItem>? checklist,
    List<String>? etiquetas,
    List<Comentario>? comentarios,
    Bloqueo? bloqueo,
    bool quitarBloqueo = false,
    List<Duration>? avisos,
  }) =>
      Pendiente(
        tarea: tarea ?? this.tarea,
        estado: estado ?? this.estado,
        responsables: responsables ?? this.responsables,
        prioridad: prioridad ?? this.prioridad,
        local: local ?? this.local,
        fecha: quitarFecha ? null : (fecha ?? this.fecha),
        hora: hora ?? this.hora,
        horaFin: horaFin ?? this.horaFin,
        notas: notas ?? this.notas,
        grupo: grupo ?? this.grupo,
        involucradas: involucradas ?? this.involucradas,
        checklist: checklist ?? this.checklist,
        etiquetas: etiquetas ?? this.etiquetas,
        comentarios: comentarios ?? this.comentarios,
        ultimoCambio: ultimoCambio,
        bloqueo: quitarBloqueo ? null : (bloqueo ?? this.bloqueo),
        avisos: avisos ?? this.avisos,
      );
}
