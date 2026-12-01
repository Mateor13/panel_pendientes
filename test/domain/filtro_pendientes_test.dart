import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/domain/entities/filtro_pendientes.dart';
import 'package:panel_pendientes/domain/entities/pendiente.dart';

// Miércoles 18 de noviembre de 2026.
final _hoy = DateTime(2026, 11, 18, 12);

Pendiente _p(
  String tarea, {
  String estado = 'En curso',
  String prioridad = 'Medio',
  String local = 'IDV',
  DateTime? fecha,
  List<String> etiquetas = const [],
}) =>
    Pendiente(
      tarea: tarea,
      estado: estado,
      responsables: const [],
      prioridad: prioridad,
      local: local,
      fecha: fecha,
      hora: '',
      horaFin: '',
      notas: '',
      hoja: 'MATEO',
      grupo: 'Mateo',
      etiquetas: etiquetas,
    );

List<String> _nombres(FiltroPendientes f, List<Pendiente> todos, {bool ignorarEstado = false}) =>
    f.filtrar(todos, _hoy, ignorarEstado: ignorarEstado).map((p) => p.tarea).toList();

void main() {
  final todos = [
    _p('abierta', fecha: DateTime(2026, 11, 18)),
    _p('hecha', estado: 'Completada', fecha: DateTime(2026, 11, 18)),
    _p('vencida', fecha: DateTime(2026, 11, 10), prioridad: 'Alta'),
    _p('sin fecha', local: 'LDU', etiquetas: ['logo']),
    _p('idea', estado: ''),
    _p('proxima semana', fecha: DateTime(2026, 11, 25)),
  ];

  test('por defecto muestra solo las abiertas', () {
    expect(_nombres(FiltroPendientes.inicial, todos), ['abierta', 'vencida', 'sin fecha', 'proxima semana']);
  });

  test('"Sin estado" y "Completada" se pueden combinar', () {
    final f = const FiltroPendientes(estados: {FiltroPendientes.sinEstado, 'Completada'});
    expect(_nombres(f, todos), ['hecha', 'idea']);
  });

  test('ignorarEstado deja pasar todos los estados (tablero)', () {
    expect(_nombres(FiltroPendientes.inicial, todos, ignorarEstado: true).length, todos.length);
  });

  test('prioridad, local y etiqueta se combinan con Y', () {
    expect(_nombres(const FiltroPendientes(prioridades: {'Alta'}), todos), ['vencida']);
    expect(_nombres(const FiltroPendientes(locales: {'LDU'}), todos), ['sin fecha']);
    expect(_nombres(const FiltroPendientes(etiquetas: {'logo'}, prioridades: {'Alta'}), todos), isEmpty);
  });

  test('filtros de fecha', () {
    expect(_nombres(const FiltroPendientes(fechas: {FiltroFecha.vencidas}), todos), ['vencida']);
    expect(_nombres(const FiltroPendientes(fechas: {FiltroFecha.hoy}), todos), ['abierta']);
    expect(_nombres(const FiltroPendientes(fechas: {FiltroFecha.sinFecha}), todos), ['sin fecha']);
    // la semana va de lunes 16 a domingo 22
    expect(_nombres(const FiltroPendientes(fechas: {FiltroFecha.semana}), todos), ['abierta']);
    expect(
      _nombres(
        FiltroPendientes(
            fechas: const {FiltroFecha.rango}, desde: DateTime(2026, 11, 20), hasta: DateTime(2026, 11, 30)),
        todos,
      ),
      ['proxima semana'],
    );
  });

  test('el texto busca en tarea y local sin importar mayúsculas', () {
    expect(_nombres(const FiltroPendientes(texto: 'LDU'), todos), ['sin fecha']);
    expect(_nombres(const FiltroPendientes(texto: 'VENC'), todos), ['vencida']);
  });

  test('activo es falso con el filtro inicial y verdadero al cambiar algo', () {
    expect(FiltroPendientes.inicial.activo, isFalse);
    expect(const FiltroPendientes(locales: {'IDV'}).activo, isTrue);
    expect(const FiltroPendientes(texto: 'x').activo, isTrue);
  });
}
