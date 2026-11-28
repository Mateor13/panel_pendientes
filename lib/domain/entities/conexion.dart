import 'persona.dart';

/// Datos para hablar con el panel y saber quién usa la app.
class Conexion {
  const Conexion({required this.url, required this.token, required this.yo});

  final String url;
  final String token;
  final Persona yo;
}
