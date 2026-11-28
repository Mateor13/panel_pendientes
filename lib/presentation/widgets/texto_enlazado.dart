import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/utils/texto_enlazado.dart';

/// Texto con enlaces tocables y @menciones resaltadas.
class TextoEnlazado extends StatefulWidget {
  const TextoEnlazado(this.texto, {super.key, this.personal = const []});

  final String texto;
  final List<String> personal;

  @override
  State<TextoEnlazado> createState() => _TextoEnlazadoState();
}

class _TextoEnlazadoState extends State<TextoEnlazado> {
  final List<TapGestureRecognizer> _toques = [];

  void _liberar() {
    for (final t in _toques) {
      t.dispose();
    }
    _toques.clear();
  }

  @override
  void dispose() {
    _liberar();
    super.dispose();
  }

  Future<void> _abrir(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    _liberar();
    final tema = Theme.of(context);
    final spans = <InlineSpan>[];
    for (final s in partirTexto(widget.texto, personal: widget.personal)) {
      switch (s.tipo) {
        case TipoSegmento.texto:
          spans.add(TextSpan(text: s.texto));
        case TipoSegmento.mencion:
          spans.add(TextSpan(
            text: s.texto,
            style: TextStyle(fontWeight: FontWeight.w600, color: tema.colorScheme.primary),
          ));
        case TipoSegmento.enlace:
          final toque = TapGestureRecognizer()..onTap = () => _abrir(s.texto);
          _toques.add(toque);
          spans.add(TextSpan(
            text: s.texto,
            style: TextStyle(color: tema.colorScheme.primary, decoration: TextDecoration.underline),
            recognizer: toque,
          ));
      }
    }
    return Text.rich(TextSpan(children: spans));
  }
}
