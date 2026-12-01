import '../entities/cambios_pendiente.dart';
import '../entities/nuevo_pendiente.dart';
import '../entities/pendiente.dart';
import '../entities/persona.dart';

/// Operaciones que modifican pendientes. Devuelven el pendiente como quedó guardado, para no tener que
/// volver a leer todo el panel; null si el panel no lo manda (versión anterior del Apps Script).
abstract class PendientesEscritura {
  Future<Pendiente?> agregar(NuevoPendiente nuevo, Persona actor);
  Future<Pendiente?> actualizar(String tarea, CambiosPendiente cambios, Persona actor);
  Future<Pendiente?> comentar(String tarea, String texto, Persona autor);

  /// Varios cambios en una sola petición. Devuelve el error de cada tarea que falló (tarea → mensaje).
  Future<Map<String, String>> actualizarVarios(Map<String, CambiosPendiente> cambios, Persona actor);
}
