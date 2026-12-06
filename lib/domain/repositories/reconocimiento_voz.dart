/// Micrófono y reconocimiento de voz del dispositivo (o del navegador).
abstract class ReconocimientoVoz {
  /// Prepara el reconocimiento y pide permiso del micrófono. false si aquí no se puede usar.
  Future<bool> preparar();

  /// Empieza a escuchar. [alTexto] recibe lo entendido hasta ahora (y si ya es definitivo);
  /// [alNivel] el volumen para animar el micrófono; [alTerminar] avisa cuando deja de escuchar;
  /// [alError] explica qué falló («no te escuché», «sin conexión»…).
  Future<void> escuchar({
    required void Function(String texto, bool definitivo) alTexto,
    void Function(double nivel)? alNivel,
    void Function()? alTerminar,
    void Function(String mensaje)? alError,
  });

  Future<void> detener();
}
