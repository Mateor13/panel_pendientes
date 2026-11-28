import '../../core/errors/app_exception.dart';
import '../entities/persona.dart';
import '../repositories/personal_repository.dart';

class AgregarPersona {
  const AgregarPersona(this._repositorio);

  final PersonalRepository _repositorio;

  Future<List<Persona>> call(String nombre, {String correo = ''}) {
    final limpio = nombre.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (!RegExp(r'^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ][A-Za-zÁÉÍÓÚÜÑáéíóúüñ ]{1,19}$').hasMatch(limpio)) {
      throw const AppException('El nombre debe tener entre 2 y 20 letras.');
    }
    return _repositorio.agregarPersona(limpio, correo: correo.trim());
  }
}
