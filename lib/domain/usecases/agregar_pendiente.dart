import '../../core/errors/app_exception.dart';
import '../entities/nuevo_pendiente.dart';
import '../entities/pendiente.dart';
import '../entities/persona.dart';
import '../repositories/pendientes_escritura.dart';

class AgregarPendiente {
  const AgregarPendiente(this._escritura);

  final PendientesEscritura _escritura;

  Future<Pendiente?> call(NuevoPendiente nuevo, Persona actor) {
    if (nuevo.tarea.trim().isEmpty) {
      throw const AppException('Escribe el nombre de la tarea.');
    }
    if (nuevo.responsables.isEmpty) {
      throw const AppException('Indica al menos un responsable.');
    }
    return _escritura.agregar(nuevo, actor);
  }
}
