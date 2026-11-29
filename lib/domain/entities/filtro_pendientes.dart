import 'pendiente.dart';

/// Opciones de fecha del filtro.
enum FiltroFecha {
  vencidas('Vencidas'),
  hoy('Hoy'),
  semana('Esta semana'),
  mes('Este mes'),
  sinFecha('Sin fecha'),
  rango('Rango…');

  const FiltroFecha(this.etiqueta);
  final String etiqueta;
}

/// Criterios para filtrar pendientes. Es inmutable y no conoce la pantalla:
/// la agenda y la lista usan el mismo objeto, así que siempre muestran lo mismo.
class FiltroPendientes {
  const FiltroPendientes({
    this.texto = '',
    this.estados = const {abiertas},
    this.prioridades = const {},
    this.locales = const {},
    this.fechas = const {},
    this.etiquetas = const {},
    this.desde,
    this.hasta,
  });

  /// Valores especiales del filtro de estado.
  static const abiertas = 'abiertas';
  static const sinEstado = 'sin';

  final String texto;
  final Set<String> estados;
  final Set<String> prioridades;
  final Set<String> locales;
  final Set<FiltroFecha> fechas;
  final Set<String> etiquetas;
  final DateTime? desde;
  final DateTime? hasta;

  static const inicial = FiltroPendientes();

  /// Hay algo distinto del filtro por defecto.
  bool get activo => !_igual(inicial);

  FiltroPendientes copyWith({
    String? texto,
    Set<String>? estados,
    Set<String>? prioridades,
    Set<String>? locales,
    Set<FiltroFecha>? fechas,
    Set<String>? etiquetas,
    DateTime? desde,
    DateTime? hasta,
    bool quitarDesde = false,
    bool quitarHasta = false,
  }) =>
      FiltroPendientes(
        texto: texto ?? this.texto,
        estados: estados ?? this.estados,
        prioridades: prioridades ?? this.prioridades,
        locales: locales ?? this.locales,
        fechas: fechas ?? this.fechas,
        etiquetas: etiquetas ?? this.etiquetas,
        desde: quitarDesde ? null : (desde ?? this.desde),
        hasta: quitarHasta ? null : (hasta ?? this.hasta),
      );

  /// [ignorarEstado] sirve para el tablero, donde cada columna ya es un estado.
  bool aplica(Pendiente p, DateTime hoy, {bool ignorarEstado = false}) =>
      _pasaTexto(p) &&
      (ignorarEstado || _pasaEstado(p)) &&
      _pasa(prioridades, p.prioridad) &&
      (locales.isEmpty || p.locales.any(locales.contains)) &&
      (etiquetas.isEmpty || p.etiquetas.any(etiquetas.contains)) &&
      _pasaFecha(p, hoy);

  List<Pendiente> filtrar(Iterable<Pendiente> todos, DateTime hoy, {bool ignorarEstado = false}) =>
      todos.where((p) => aplica(p, hoy, ignorarEstado: ignorarEstado)).toList();

  bool _pasaTexto(Pendiente p) {
    final t = texto.trim().toLowerCase();
    if (t.isEmpty) return true;
    return p.tarea.toLowerCase().contains(t) || p.local.toLowerCase().contains(t) || p.notas.toLowerCase().contains(t);
  }

  bool _pasaEstado(Pendiente p) {
    if (estados.isEmpty) return true;
    if (estados.contains(abiertas) && p.estaAbierta) return true;
    if (estados.contains(sinEstado) && p.estado.isEmpty) return true;
    return estados.contains(p.estado);
  }

  static bool _pasa(Set<String> elegidos, String valor) => elegidos.isEmpty || elegidos.contains(valor);

  bool _pasaFecha(Pendiente p, DateTime hoy) {
    if (fechas.isEmpty) return true;
    return fechas.any((f) => _cumple(f, p, DateTime(hoy.year, hoy.month, hoy.day)));
  }

  bool _cumple(FiltroFecha f, Pendiente p, DateTime hoy) {
    final fecha = p.fecha == null ? null : DateTime(p.fecha!.year, p.fecha!.month, p.fecha!.day);
    switch (f) {
      case FiltroFecha.sinFecha:
        return fecha == null;
      case FiltroFecha.vencidas:
        return p.estaVencida(hoy);
      case FiltroFecha.hoy:
        return fecha == hoy;
      case FiltroFecha.semana:
        if (fecha == null) return false;
        final lunes = hoy.subtract(Duration(days: hoy.weekday - 1));
        return !fecha.isBefore(lunes) && fecha.isBefore(lunes.add(const Duration(days: 7)));
      case FiltroFecha.mes:
        return fecha != null && fecha.year == hoy.year && fecha.month == hoy.month;
      case FiltroFecha.rango:
        if (fecha == null) return false;
        if (desde != null && fecha.isBefore(desde!)) return false;
        if (hasta != null && fecha.isAfter(hasta!)) return false;
        return true;
    }
  }

  bool _igual(FiltroPendientes o) =>
      texto == o.texto &&
      _mismo(estados, o.estados) &&
      prioridades.isEmpty &&
      locales.isEmpty &&
      fechas.isEmpty &&
      etiquetas.isEmpty &&
      desde == null &&
      hasta == null;

  static bool _mismo(Set<String> a, Set<String> b) => a.length == b.length && a.containsAll(b);
}
