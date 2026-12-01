import '../entities/conexion.dart';
import '../entities/persona.dart';

abstract class AjustesRepository {
  /// Dirección y credencial para hablar con el panel; null si falta configuración
  /// (o, con intermediario, si aún no se escribió la clave de equipo).
  Conexion? leerConexion();

  /// La app habla con el intermediario de Vercel (el token vive allí) y pide una clave de equipo.
  bool get usaIntermediario;

  /// Clave de equipo guardada en el dispositivo (solo con intermediario).
  Future<String?> leerClave();
  Future<void> guardarClave(String clave);
  Future<void> olvidarClave();

  /// Quién está usando la app en este dispositivo (null si aún no se eligió).
  Future<Persona?> leerYo();
  Future<void> guardarYo(Persona yo);
  Future<void> olvidarYo();
}
