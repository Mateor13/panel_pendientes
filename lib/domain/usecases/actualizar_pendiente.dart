import '../entities/cambios_pendiente.dart';
import '../entities/persona.dart';
import '../repositories/pendientes_escritura.dart';

/// Aplica un conjunto de cambios a un pendiente (lo usa la edición en lote).
class ActualizarPendiente {
  const ActualizarPendiente(this._escritura);

  final PendientesEscritura _escritura;

  Future<void> call(String tarea, CambiosPendiente cambios, Persona actor) =>
      _escritura.actualizar(tarea, cambios, actor);
}
