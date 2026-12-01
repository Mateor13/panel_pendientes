import '../entities/cambios_pendiente.dart';
import '../entities/pendiente.dart';
import '../entities/persona.dart';
import '../repositories/pendientes_escritura.dart';

/// Aplica un conjunto de cambios a un pendiente, o a varios en una sola petición (edición en lote).
class ActualizarPendiente {
  const ActualizarPendiente(this._escritura);

  final PendientesEscritura _escritura;

  Future<Pendiente?> call(String tarea, CambiosPendiente cambios, Persona actor) =>
      _escritura.actualizar(tarea, cambios, actor);

  Future<Map<String, String>> varios(Map<String, CambiosPendiente> cambios, Persona actor) =>
      _escritura.actualizarVarios(cambios, actor);
}
