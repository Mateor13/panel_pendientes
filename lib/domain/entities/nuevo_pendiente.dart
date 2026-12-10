import 'pendiente.dart';
import 'persona.dart';
import 'plantilla.dart';

/// Datos para crear un pendiente.
class NuevoPendiente {
  const NuevoPendiente({
    required this.tarea,
    required this.estado,
    required this.prioridad,
    required this.responsables,
    this.locales = const [],
    this.fecha,
    this.hora = '',
    this.notas = '',
    this.pasos = const [],
    this.pasosHechos = const {},
    this.etiquetas = const [],
    this.avisos = const [],
  });

  final String tarea;
  final String estado;
  final String prioridad;
  final List<Persona> responsables;
  final List<String> locales;
  final DateTime? fecha;
  final String hora;
  final String notas;

  /// Textos de la checklist.
  final List<String> pasos;

  /// Posiciones (en [pasos]) de los pasos que ya se crean marcados como hechos.
  final Set<int> pasosHechos;
  final List<String> etiquetas;

  /// Recordatorios propios (cuánto antes avisa).
  final List<Duration> avisos;

  /// Copia de un pendiente existente: mismo contenido, pasos sin hacer y un estado inicial.
  factory NuevoPendiente.copiaDe(Pendiente p, {required List<Persona> responsables, required String estadoInicial}) =>
      NuevoPendiente(
        tarea: '${p.tarea} (copia)',
        estado: p.estaCompletada ? estadoInicial : p.estado,
        prioridad: p.prioridad,
        responsables: responsables,
        locales: p.locales,
        fecha: p.fecha,
        hora: p.hora,
        notas: p.notas,
        pasos: p.checklist.map((c) => c.texto).toList(),
        etiquetas: p.etiquetas,
        avisos: p.avisos,
      );

  /// Punto de partida de un formulario nuevo a partir de una plantilla.
  factory NuevoPendiente.dePlantilla(
    Plantilla pl, {
    required List<Persona> responsables,
    required String estadoInicial,
    required String prioridadPorDefecto,
  }) =>
      NuevoPendiente(
        tarea: pl.tarea,
        estado: estadoInicial,
        prioridad: pl.prioridad.isEmpty ? prioridadPorDefecto : pl.prioridad,
        responsables: responsables,
        locales: pl.locales,
        notas: pl.notas,
        pasos: pl.pasos,
        etiquetas: pl.etiquetas,
      );
}
