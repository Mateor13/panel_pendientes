import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../domain/repositories/reconocimiento_voz.dart';

/// Reconocimiento de voz con `speech_to_text`: el del sistema en Android/iOS y el del navegador en la web
/// (Chrome y Edge; Firefox no lo tiene).
class ReconocimientoVozImpl implements ReconocimientoVoz {
  final _voz = SpeechToText();
  bool _listo = false;
  String? _idioma;
  void Function()? _alTerminar;
  void Function(String)? _alError;

  @override
  Future<bool> preparar() async {
    // Solo se recuerda el éxito: si antes se negó el permiso del micrófono, se vuelve a intentar.
    if (!_listo) {
      try {
        _listo = await _voz.initialize(
          onStatus: (s) {
            if (s == SpeechToText.doneStatus || s == SpeechToText.notListeningStatus) _alTerminar?.call();
          },
          onError: (e) {
            final mensaje = _mensajeDeError(e.errorMsg);
            if (mensaje != null) _alError?.call(mensaje);
            _alTerminar?.call();
          },
        );
      } catch (_) {
        _listo = false;
      }
    }
    if (_listo && _idioma == null) _idioma = await _elegirEspanol();
    return _listo;
  }

  /// El español del propio dispositivo (p. ej. es-EC entiende mejor el acento de Ecuador); si el teléfono
  /// está en otro idioma, el español latinoamericano que haya, y si no, el de España.
  Future<String?> _elegirEspanol() async {
    final sistema = PlatformDispatcher.instance.locale;
    if (kIsWeb) {
      return sistema.languageCode == 'es' && sistema.countryCode != null ? 'es-${sistema.countryCode}' : 'es-419';
    }
    try {
      final idiomas = await _voz.locales();
      final es = idiomas.where((l) => l.localeId.toLowerCase().startsWith('es')).toList();
      if (es.isEmpty) return null;
      String clave(String id) => id.toLowerCase().replaceAll('-', '_');
      final preferidos = [
        if (sistema.languageCode == 'es' && sistema.countryCode != null) 'es_${sistema.countryCode}',
        'es_ec', 'es_419', 'es_us', 'es_co', 'es_mx', 'es_es',
      ].map(clave);
      for (final p in preferidos) {
        for (final l in es) {
          if (clave(l.localeId) == p) return l.localeId;
        }
      }
      return es.first.localeId;
    } catch (_) {
      return null;
    }
  }

  /// Mensaje para quien dicta. null si no hace falta decir nada (p. ej. se detuvo a propósito).
  static String? _mensajeDeError(String codigo) => switch (codigo) {
        'error_no_match' || 'error_speech_timeout' => 'No te escuché bien. Toca el micrófono y vuelve a intentarlo.',
        'error_network' || 'error_network_timeout' || 'network' =>
          'Sin conexión para reconocer la voz. Revisa internet o escribe la frase.',
        'error_permission' || 'error_insufficient_permissions' || 'not-allowed' =>
          'Falta el permiso del micrófono. Actívalo en los ajustes del teléfono o del navegador.',
        'error_busy' || 'error_recognizer_busy' => 'El micrófono está ocupado. Espera un momento y vuelve a intentarlo.',
        'error_audio' || 'audio-capture' => 'No se pudo usar el micrófono.',
        'error_client' || 'aborted' => null,
        _ => 'No se pudo reconocer la voz. Vuelve a intentarlo o escribe la frase.',
      };

  @override
  Future<void> escuchar({
    required void Function(String texto, bool definitivo) alTexto,
    void Function(double nivel)? alNivel,
    void Function()? alTerminar,
    void Function(String mensaje)? alError,
  }) async {
    _alTerminar = alTerminar;
    _alError = alError;
    await _voz.listen(
      onResult: (r) => alTexto(r.recognizedWords, r.finalResult),
      onSoundLevelChange: alNivel,
      listenOptions: SpeechListenOptions(
        localeId: _idioma,
        partialResults: true,
        cancelOnError: true,
        listenMode: ListenMode.dictation,
        listenFor: const Duration(seconds: 45),
        pauseFor: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Future<void> detener() async {
    _alTerminar = null;
    _alError = null;
    if (_voz.isListening) await _voz.stop();
  }
}
