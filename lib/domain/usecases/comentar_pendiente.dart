import '../../core/errors/app_exception.dart';
import '../entities/pendiente.dart';
import '../entities/persona.dart';
import '../repositories/pendientes_escritura.dart';

class ComentarPendiente {
  const ComentarPendiente(this._escritura);

  final PendientesEscritura _escritura;

  Future<Pendiente?> call(String tarea, String texto, Persona autor) {
    if (texto.trim().isEmpty) throw const AppException('Escribe el comentario.');
    return _escritura.comentar(tarea, texto.trim(), autor);
  }
}
