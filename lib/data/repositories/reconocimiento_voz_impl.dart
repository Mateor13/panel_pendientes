import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../domain/repositories/reconocimiento_voz.dart';

/// Reconocimiento de voz con `speech_to_text`: el del sistema en Android/iOS y el del navegador en la web
/// (Chrome y Edge; Firefox no lo tiene).
class ReconocimientoVozImpl implements ReconocimientoVoz {
  final _voz = SpeechToText();
  bool? _listo;
  String? _idioma;
  void Function()? _alTerminar;

  @override
  Future<bool> preparar() async {
    try {
      _listo ??= await _voz.initialize(
        onStatus: (s) {
          if (s == SpeechToText.doneStatus || s == SpeechToText.notListeningStatus) _alTerminar?.call();
        },
        onError: (_) => _alTerminar?.call(),
      );
    } catch (_) {
      _listo = false;
    }
    if (_listo! && _idioma == null) _idioma = await _elegirEspanol();
    return _listo!;
  }

  /// El español del dispositivo (prefiere es_ES); en la web basta con pedir "es-ES".
  Future<String?> _elegirEspanol() async {
    if (kIsWeb) return 'es-ES';
    try {
      final idiomas = await _voz.locales();
      final es = idiomas.where((l) => l.localeId.toLowerCase().startsWith('es')).toList();
      if (es.isEmpty) return null;
      return es
          .firstWhere((l) => l.localeId.toLowerCase().replaceAll('-', '_') == 'es_es', orElse: () => es.first)
          .localeId;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> escuchar({
    required void Function(String texto, bool definitivo) alTexto,
    void Function(double nivel)? alNivel,
    void Function()? alTerminar,
  }) async {
    _alTerminar = alTerminar;
    await _voz.listen(
      onResult: (r) => alTexto(r.recognizedWords, r.finalResult),
      onSoundLevelChange: alNivel,
      listenOptions: SpeechListenOptions(
        localeId: _idioma,
        partialResults: true,
        cancelOnError: true,
        listenMode: ListenMode.dictation,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Future<void> detener() async {
    _alTerminar = null;
    if (_voz.isListening) await _voz.stop();
  }
}
