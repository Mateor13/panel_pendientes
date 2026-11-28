class OpcionesHoja {
  const OpcionesHoja({required this.estados, required this.prioridades, required this.locales});

  final List<String> estados;
  final List<String> prioridades;
  final List<String> locales;
}

class Configuracion {
  const Configuracion(this.hojas);

  final Map<String, OpcionesHoja> hojas;

  static const String hojaEquipo = 'EQUIPO DINAMITA';

  /// La pestaña de equipo tiene la lista más completa de opciones.
  OpcionesHoja get opciones =>
      hojas[hojaEquipo] ??
      (hojas.isNotEmpty
          ? hojas.values.first
          : const OpcionesHoja(estados: [], prioridades: [], locales: []));
}
