/// Error de la aplicación con un mensaje que se puede mostrar al usuario.
class AppException implements Exception {
  const AppException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}
