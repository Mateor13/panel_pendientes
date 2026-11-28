/// Personas que usan el panel.
enum Persona {
  mateo('Mateo'),
  joss('Joss');

  const Persona(this.nombre);

  final String nombre;
}

/// A quién pertenece un pendiente.
enum Grupo {
  mateo('Mateo'),
  joss('Joss'),
  compartidas('Compartidas');

  const Grupo(this.etiqueta);

  final String etiqueta;
}
