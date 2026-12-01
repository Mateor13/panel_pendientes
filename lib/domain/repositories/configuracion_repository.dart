import '../entities/avisos_correo.dart';
import '../entities/configuracion.dart';

/// Ajustes que viven en el panel (compartidos por todo el equipo).
abstract class ConfiguracionRepository {
  /// Reemplaza las listas de estados, prioridades y locales (en su orden). Los [renombres] se aplican también
  /// a los pendientes que usan esas opciones. Devuelve cuántos pendientes cambiaron.
  Future<int> guardarListas(OpcionesHoja listas, {List<Renombre> renombres = const []});

  Future<AvisosCorreo> leerAvisos();
  Future<AvisosCorreo> guardarAvisos(AvisosCorreo avisos);

  /// Manda el resumen semanal ahora mismo. Devuelve a cuántas personas se envió.
  Future<int> enviarResumenSemanal();
}
