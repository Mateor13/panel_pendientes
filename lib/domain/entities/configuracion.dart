class OpcionesHoja {
  const OpcionesHoja({required this.estados, required this.prioridades, required this.locales});

  static const vacias = OpcionesHoja(estados: [], prioridades: [], locales: []);

  final List<String> estados;
  final List<String> prioridades;
  final List<String> locales;

  OpcionesHoja copyWith({List<String>? estados, List<String>? prioridades, List<String>? locales}) => OpcionesHoja(
        estados: estados ?? this.estados,
        prioridades: prioridades ?? this.prioridades,
        locales: locales ?? this.locales,
      );
}

class Configuracion {
  const Configuracion(this.hojas, {this.extras = OpcionesHoja.vacias});

  final Map<String, OpcionesHoja> hojas;

  /// Opciones agregadas desde Ajustes (se suman a todas las pestañas y se pueden quitar).
  /// Las demás vienen fijas con la hoja.
  final OpcionesHoja extras;

  static const String hojaEquipo = 'EQUIPO DINAMITA';

  /// La pestaña de equipo tiene la lista más completa de opciones.
  OpcionesHoja get opciones => hojas[hojaEquipo] ?? (hojas.isNotEmpty ? hojas.values.first : OpcionesHoja.vacias);
}
