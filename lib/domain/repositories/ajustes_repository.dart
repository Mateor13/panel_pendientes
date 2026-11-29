import '../entities/conexion.dart';
import '../entities/persona.dart';

abstract class AjustesRepository {
  /// URL y token del panel; null si la app se compiló sin ellos.
  Conexion? leerConexion();

  /// Quién está usando la app en este dispositivo (null si aún no se eligió).
  Future<Persona?> leerYo();
  Future<void> guardarYo(Persona yo);
  Future<void> olvidarYo();
}
