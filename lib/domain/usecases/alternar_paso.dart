import '../../core/errors/app_exception.dart';
import '../entities/cambios_pendiente.dart';
import '../entities/checklist_item.dart';
import '../entities/pendiente.dart';
import '../entities/persona.dart';
import '../repositories/pendientes_escritura.dart';

/// Marca o desmarca un paso de la checklist y devuelve la lista nueva.
class AlternarPaso {
  const AlternarPaso(this._escritura);

  final PendientesEscritura _escritura;

  Future<List<ChecklistItem>> call(Pendiente pendiente, int indice, Persona actor) async {
    if (indice < 0 || indice >= pendiente.checklist.length) {
      throw const AppException('Ese paso ya no existe.');
    }
    final nueva = [
      for (var i = 0; i < pendiente.checklist.length; i++)
        i == indice
            ? pendiente.checklist[i].copyWith(hecho: !pendiente.checklist[i].hecho)
            : pendiente.checklist[i],
    ];
    await _escritura.actualizar(pendiente.tarea, CambiosPendiente(checklist: nueva), actor);
    return nueva;
  }
}
