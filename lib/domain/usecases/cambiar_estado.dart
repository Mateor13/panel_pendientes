import '../entities/cambios_pendiente.dart';
import '../entities/pendiente.dart';
import '../entities/persona.dart';
import '../repositories/pendientes_escritura.dart';

class CambiarEstado {
  const CambiarEstado(this._escritura);

  final PendientesEscritura _escritura;

  Future<Pendiente?> call(String tarea, String estado, Persona actor) =>
      _escritura.actualizar(tarea, CambiosPendiente(estado: estado), actor);
}
