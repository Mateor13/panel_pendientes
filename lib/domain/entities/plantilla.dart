/// Molde para crear pendientes parecidos (por ejemplo, la revisión de antes de un partido).
class Plantilla {
  const Plantilla({
    required this.nombre,
    this.tarea = '',
    this.prioridad = '',
    this.responsables = const [],
    this.locales = const [],
    this.notas = '',
    this.pasos = const [],
    this.etiquetas = const [],
  });

  final String nombre;
  final String tarea;
  final String prioridad;
  final List<String> responsables;
  final List<String> locales;
  final String notas;
  final List<String> pasos;
  final List<String> etiquetas;

  static const maximo = 6;

  Map<String, dynamic> toJson() => {
        'nombre': nombre,
        'tarea': tarea,
        'prioridad': prioridad,
        'responsables': responsables,
        'locales': locales,
        'notas': notas,
        'pasos': pasos,
        'etiquetas': etiquetas,
      };

  /// Tolera datos incompletos o de otra versión: lo que no sirva se descarta.
  static Plantilla? desdeJson(Object? crudo) {
    if (crudo is! Map) return null;
    final nombre = '${crudo['nombre'] ?? ''}'.trim();
    if (nombre.isEmpty) return null;
    List<String> textos(Object? v, int max) =>
        v is List ? v.whereType<String>().take(max).toList() : const [];
    return Plantilla(
      nombre: nombre.length > 40 ? nombre.substring(0, 40) : nombre,
      tarea: '${crudo['tarea'] ?? ''}',
      prioridad: '${crudo['prioridad'] ?? ''}',
      responsables: textos(crudo['responsables'], 8),
      locales: textos(crudo['locales'], 8),
      notas: '${crudo['notas'] ?? ''}',
      pasos: textos(crudo['pasos'], 12),
      etiquetas: textos(crudo['etiquetas'], 4),
    );
  }
}
