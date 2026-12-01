class OpcionesHoja {
  const OpcionesHoja({required this.estados, required this.prioridades, required this.locales});

  static const vacias = OpcionesHoja(estados: [], prioridades: [], locales: []);

  final List<String> estados;
  final List<String> prioridades;
  final List<String> locales;

  List<String> de(TipoOpcion tipo) => switch (tipo) {
        TipoOpcion.estados => estados,
        TipoOpcion.prioridades => prioridades,
        TipoOpcion.locales => locales,
      };

  OpcionesHoja con(TipoOpcion tipo, List<String> valores) => switch (tipo) {
        TipoOpcion.estados => copyWith(estados: valores),
        TipoOpcion.prioridades => copyWith(prioridades: valores),
        TipoOpcion.locales => copyWith(locales: valores),
      };

  OpcionesHoja copyWith({List<String>? estados, List<String>? prioridades, List<String>? locales}) => OpcionesHoja(
        estados: estados ?? this.estados,
        prioridades: prioridades ?? this.prioridades,
        locales: locales ?? this.locales,
      );
}

/// Las tres listas que se editan en Ajustes. El nombre coincide con la clave que usa el panel.
enum TipoOpcion { estados, prioridades, locales }

/// Cambio de nombre de una opción: el panel lo aplica también a los pendientes que la usan.
class Renombre {
  const Renombre(this.tipo, this.de, this.a);

  final TipoOpcion tipo;
  final String de;
  final String a;
}

class Configuracion {
  const Configuracion({this.listas = OpcionesHoja.vacias, this.protegidas = estadosProtegidos});

  /// Estados, prioridades y locales que se pueden elegir, en su orden (se editan en Ajustes).
  final OpcionesHoja listas;

  /// Estados que no se pueden quitar ni renombrar: el panel depende de ellos (vencidas, bloqueos, repetición).
  final List<String> protegidas;

  static const estadosProtegidos = ['No iniciada', 'Bloqueada', 'Completada'];

  /// Las opciones para elegir (lo mismo que [listas]).
  OpcionesHoja get opciones => listas;

  bool esProtegida(TipoOpcion tipo, String valor) =>
      tipo == TipoOpcion.estados && protegidas.any((p) => p.toLowerCase() == valor.trim().toLowerCase());
}
