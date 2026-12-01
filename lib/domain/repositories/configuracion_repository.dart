import '../entities/avisos_correo.dart';
import '../entities/configuracion.dart';

/// Ajustes que viven en el panel (compartidos por todo el equipo).
abstract class ConfiguracionRepository {
  /// Reemplaza los estados, prioridades y locales agregados.
  Future<void> guardarOpciones(OpcionesHoja extras);

  Future<AvisosCorreo> leerAvisos();
  Future<AvisosCorreo> guardarAvisos(AvisosCorreo avisos);

  /// Manda el resumen semanal ahora mismo. Devuelve a cuántas personas se envió.
  Future<int> enviarResumenSemanal();
}
