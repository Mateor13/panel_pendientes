/// Una persona del personal. La lista la define el panel (Mateo y Joss siempre están).
class Persona {
  const Persona(this.nombre);

  final String nombre;

  static const mateo = Persona('Mateo');
  static const joss = Persona('Joss');
  static const base = [mateo, joss];

  /// Mateo y Joss no se pueden quitar.
  bool get esBase => nombre == 'Mateo' || nombre == 'Joss';

  @override
  bool operator ==(Object other) => other is Persona && other.nombre == nombre;

  @override
  int get hashCode => nombre.hashCode;

  @override
  String toString() => nombre;
}
