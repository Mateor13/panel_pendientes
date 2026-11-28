/// Un trozo de texto: normal, un enlace web o una mención (@nombre).
enum TipoSegmento { texto, enlace, mencion }

class Segmento {
  const Segmento(this.tipo, this.texto);

  final TipoSegmento tipo;
  final String texto;

  @override
  bool operator ==(Object other) => other is Segmento && other.tipo == tipo && other.texto == texto;

  @override
  int get hashCode => Object.hash(tipo, texto);

  @override
  String toString() => '$tipo:$texto';
}

final _patron = RegExp(r'''(https?://[^\s<>"']+)|(^|\s)(@[A-Za-zÁÉÍÓÚÑáéíóúñ]+)''');

/// Separa un texto en trozos. Solo se aceptan enlaces http(s); una @mención solo cuenta si el nombre está en [personal]
/// ("@ana" no es "@anais"), y no cuenta dentro de un correo ("a@b.com").
List<Segmento> partirTexto(String texto, {List<String> personal = const []}) {
  final conocidos = personal.map((e) => e.toLowerCase()).toSet();
  final out = <Segmento>[];
  var ultimo = 0;
  void normal(String t) {
    if (t.isEmpty) return;
    if (out.isNotEmpty && out.last.tipo == TipoSegmento.texto) {
      out[out.length - 1] = Segmento(TipoSegmento.texto, out.last.texto + t);
    } else {
      out.add(Segmento(TipoSegmento.texto, t));
    }
  }

  for (final m in _patron.allMatches(texto)) {
    final url = m.group(1);
    if (url != null) {
      final limpia = url.replaceFirst(RegExp(r'[.,;:)\]]+$'), '');
      normal(texto.substring(ultimo, m.start));
      out.add(Segmento(TipoSegmento.enlace, limpia));
      ultimo = m.start + limpia.length;
    } else {
      final nombre = m.group(3)!;
      if (!conocidos.contains(nombre.substring(1).toLowerCase())) continue;
      normal(texto.substring(ultimo, m.start) + (m.group(2) ?? ''));
      out.add(Segmento(TipoSegmento.mencion, nombre));
      ultimo = m.end;
    }
  }
  normal(texto.substring(ultimo));
  return out;
}
