import '../entities/cambios_pendiente.dart';
import '../entities/pendiente.dart';
import '../entities/persona.dart';
import '../repositories/pendientes_escritura.dart';

class ReprogramarPendiente {
  const ReprogramarPendiente(this._escritura);

  final PendientesEscritura _escritura;

  Future<Pendiente?> call(String tarea, DateTime fecha, Persona actor) =>
      _escritura.actualizar(tarea, CambiosPendiente(fecha: fecha), actor);
}
