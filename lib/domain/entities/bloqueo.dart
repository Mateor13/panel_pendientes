/// Por qué está bloqueado un pendiente y, si aplica, de qué otro pendiente depende.
class Bloqueo {
  const Bloqueo({this.motivo = '', this.quien = '', this.dependeDe = ''});

  final String motivo;
  final String quien;

  /// Nombre del pendiente que debe terminar antes. Vacío si no depende de ninguno.
  final String dependeDe;

  bool get tieneDependencia => dependeDe.isNotEmpty;
}
