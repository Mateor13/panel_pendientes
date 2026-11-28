class Comentario {
  const Comentario({required this.autor, required this.texto, required this.fecha});

  final String autor;
  final String texto;

  /// Texto tal como lo guarda el panel: "2026-11-28T16:00".
  final String fecha;
}
