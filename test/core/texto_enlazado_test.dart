import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/core/utils/texto_enlazado.dart';

void main() {
  const personal = ['Mateo', 'Joss', 'Ana'];

  test('un enlace y una mención conocida', () {
    expect(partirTexto('Mira https://a.com/x. Avisa a @Joss ya', personal: personal), const [
      Segmento(TipoSegmento.texto, 'Mira '),
      Segmento(TipoSegmento.enlace, 'https://a.com/x'),
      Segmento(TipoSegmento.texto, '. Avisa a '),
      Segmento(TipoSegmento.mencion, '@Joss'),
      Segmento(TipoSegmento.texto, ' ya'),
    ]);
  });

  test('"@anais" no es "@Ana" y una mención desconocida queda como texto', () {
    expect(partirTexto('hola @anais', personal: personal), const [Segmento(TipoSegmento.texto, 'hola @anais')]);
  });

  test('una mención no distingue mayúsculas', () {
    expect(partirTexto('@joss', personal: personal), const [Segmento(TipoSegmento.mencion, '@joss')]);
  });

  test('un correo no es una mención', () {
    expect(partirTexto('escribe a mail@joss.com', personal: personal),
        const [Segmento(TipoSegmento.texto, 'escribe a mail@joss.com')]);
  });

  test('solo http(s): javascript: y html quedan como texto', () {
    expect(partirTexto('javascript:alert(1) <b>x</b>'),
        const [Segmento(TipoSegmento.texto, 'javascript:alert(1) <b>x</b>')]);
  });

  test('texto vacío', () {
    expect(partirTexto(''), isEmpty);
  });
}
