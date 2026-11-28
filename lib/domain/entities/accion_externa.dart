/// Pantallas a las que se puede saltar desde fuera de la app (el orden coincide con las pestañas).
enum Seccion { hoy, calendario, lista, tablero }

/// Algo que se pidió desde fuera de la app: un enlace, un atajo de Android o el Asistente de Google.
sealed class AccionExterna {
  const AccionExterna();
}

class AbrirSeccion extends AccionExterna {
  const AbrirSeccion(this.seccion);
  final Seccion seccion;

  @override
  bool operator ==(Object other) => other is AbrirSeccion && other.seccion == seccion;
  @override
  int get hashCode => seccion.hashCode;
}

class NuevoPorEnlace extends AccionExterna {
  const NuevoPorEnlace({this.tarea = '', this.fecha});
  final String tarea;
  final DateTime? fecha;

  @override
  bool operator ==(Object other) => other is NuevoPorEnlace && other.tarea == tarea && other.fecha == fecha;
  @override
  int get hashCode => Object.hash(tarea, fecha);
}
