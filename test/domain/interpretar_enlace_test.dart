import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/domain/entities/accion_externa.dart';
import 'package:panel_pendientes/domain/usecases/interpretar_enlace.dart';

void main() {
  AccionExterna? ir(String url) => interpretarEnlace(Uri.parse(url));

  group('nuevo', () {
    test('con tarea y fecha', () {
      expect(ir('panelpendientes://nuevo?tarea=Revisar%20PinPads&fecha=2026-12-02'),
          NuevoPorEnlace(tarea: 'Revisar PinPads', fecha: DateTime(2026, 12, 2)));
    });
    test('sin datos abre un formulario vacío', () {
      expect(ir('panelpendientes://nuevo'), const NuevoPorEnlace());
    });
    test('fecha inválida se ignora', () {
      expect(ir('panelpendientes://nuevo?tarea=x&fecha=manana'), const NuevoPorEnlace(tarea: 'x'));
    });
    test('recorta tareas larguísimas', () {
      final largo = 'a' * 500;
      expect((ir('panelpendientes://nuevo?tarea=$largo')! as NuevoPorEnlace).tarea.length, 200);
    });
  });

  group('abrir', () {
    test('secciones exactas', () {
      expect(ir('panelpendientes://abrir?seccion=calendario'), const AbrirSeccion(Seccion.calendario));
      expect(ir('panelpendientes://abrir?seccion=tablero'), const AbrirSeccion(Seccion.tablero));
    });
    test('frases dichas por voz', () {
      expect(ir('panelpendientes://abrir?seccion=pendientes%20de%20hoy'), const AbrirSeccion(Seccion.hoy));
      expect(ir('panelpendientes://abrir?seccion=la%20agenda'), const AbrirSeccion(Seccion.calendario));
      expect(ir('panelpendientes://abrir?seccion=Todos%20los%20pendientes'), const AbrirSeccion(Seccion.lista));
      expect(ir('panelpendientes://abrir?seccion=el%20Tablero'), const AbrirSeccion(Seccion.tablero));
    });
    test('algo que no se entiende abre Hoy', () {
      expect(ir('panelpendientes://abrir?seccion=zzz'), const AbrirSeccion(Seccion.hoy));
      expect(ir('panelpendientes://abrir'), const AbrirSeccion(Seccion.hoy));
    });
  });

  test('enlaces de otras apps o desconocidos se ignoran', () {
    expect(ir('https://example.com/nuevo?tarea=x'), isNull);
    expect(ir('otraapp://nuevo'), isNull);
    expect(ir('panelpendientes://borrar?todo=1'), isNull);
  });

  test('el orden de Seccion coincide con las pestañas', () {
    expect(Seccion.values, [Seccion.hoy, Seccion.calendario, Seccion.lista, Seccion.tablero]);
  });
}
