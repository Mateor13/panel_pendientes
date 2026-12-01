import '../entities/persona.dart';

/// Altas y bajas del personal.
abstract class PersonalRepository {
  /// Agrega la persona al personal. Devuelve la lista actualizada.
  Future<List<Persona>> agregarPersona(String nombre, {String correo = ''});

  /// Quita a una persona agregada. Devuelve la lista actualizada.
  Future<List<Persona>> quitarPersona(String nombre);
}
