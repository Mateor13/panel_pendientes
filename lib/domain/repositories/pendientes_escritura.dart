import '../entities/cambios_pendiente.dart';
import '../entities/nuevo_pendiente.dart';
import '../entities/persona.dart';

/// Operaciones que modifican pendientes.
abstract class PendientesEscritura {
  Future<void> agregar(NuevoPendiente nuevo, Persona actor);
  Future<void> actualizar(String tarea, CambiosPendiente cambios, Persona actor);
  Future<void> comentar(String tarea, String texto, Persona autor);
}
