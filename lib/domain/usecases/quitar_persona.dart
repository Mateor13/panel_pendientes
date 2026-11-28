import '../../core/errors/app_exception.dart';
import '../entities/persona.dart';
import '../repositories/personal_repository.dart';

class QuitarPersona {
  const QuitarPersona(this._repositorio);

  final PersonalRepository _repositorio;

  Future<List<Persona>> call(Persona persona) {
    if (persona.esBase) throw const AppException('Mateo y Joss no se pueden quitar.');
    return _repositorio.quitarPersona(persona.nombre);
  }
}
