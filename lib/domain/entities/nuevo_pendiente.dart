import 'persona.dart';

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
  });

  final String tarea;
  final String estado;
  final String prioridad;
  final List<Persona> responsables;
  final List<String> locales;
  final DateTime? fecha;
  final String hora;
  final String notas;
}
