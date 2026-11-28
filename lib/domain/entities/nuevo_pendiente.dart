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
    this.etiquetas = const [],
  });

  final String tarea;
  final String estado;
  final String prioridad;
  final List<Persona> responsables;
  final List<String> locales;
  final DateTime? fecha;
  final String hora;
  final String notas;

  /// Textos de la checklist (los pasos nuevos siempre empiezan sin hacer).
  final List<String> pasos;
  final List<String> etiquetas;

  /// Copia de un pendiente existente: mismo contenido, pasos sin hacer y un estado inicial.
  factory NuevoPendiente.copiaDe(Pendiente p, {required List<Persona> responsables, required String estadoInicial}) =>
      NuevoPendiente(
        tarea: '${p.tarea} (copia)',
        estado: p.estaCompletada ? estadoInicial : p.estado,
        prioridad: p.prioridad,
        responsables: responsables,
        locales: p.local.isEmpty ? const [] : p.local.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
        fecha: p.fecha,
        hora: p.hora,
        notas: p.notas,
        pasos: p.checklist.map((c) => c.texto).toList(),
        etiquetas: p.etiquetas,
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
