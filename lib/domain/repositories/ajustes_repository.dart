import '../entities/conexion.dart';

abstract class AjustesRepository {
  Future<Conexion?> leer();
  Future<void> guardar(Conexion conexion);
}
