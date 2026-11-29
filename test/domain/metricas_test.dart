import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/domain/entities/pendiente.dart';
import 'package:panel_pendientes/domain/usecases/calcular_metricas.dart';

import '../support/pendientes_de_prueba.dart';

void main() {
  // Miércoles 18 de noviembre de 2026.
  final ahora = hoyDePrueba;
  DateTime d(int n) => DateTime(2026, 11, 18 + n);

  final lista = [
    pendienteDe('vencido', fecha: d(-2), prioridad: 'Alta', local: 'IDV, AQUA'),
    pendienteDe('hoy', fecha: d(0), local: 'IDV'),
    pendienteDe('pasado mañana', fecha: d(2), prioridad: 'Bajo'),
    pendienteDe('en 10 días', fecha: d(10)),
    pendienteDe('sin fecha', estado: 'Bloqueada', involucradas: const []),
    pendienteDe('hecho', estado: 'Completada', fecha: d(-1)),
    pendienteDe('sin estado', estado: ''),
  ];
  final m = calcularMetricas(lista, ahora, estados: const ['No iniciada', 'En curso', 'Bloqueada', 'Completada']);

  test('totales y vencidos', () {
    expect(m.total, 7);
    expect(m.abiertos, 5); // sin estado no cuenta como abierto
    expect(m.completados, 1);
    expect(m.vencidos, 1);
    expect(m.paraHoy, 1);
    expect(m.proximos7, 1);
    expect(m.sinFecha, 1);
    expect(m.sinResponsable, 1);
    expect(m.bloqueados, 1);
    expect(m.altaAbiertas, 1);
  });

  test('porcentajes', () {
    expect(m.cumplimiento, closeTo(1 / 7, 1e-9));
    expect(m.atraso, closeTo(1 / 4, 1e-9)); // 1 vencido de 4 abiertos con fecha
  });

  test('por estado en el orden del panel, sin los vacíos y «Sin estado» al final', () {
    expect(m.porEstado.keys.toList(), ['En curso', 'Bloqueada', 'Completada', 'Sin estado']);
    expect(m.porEstado['En curso'], 4);
  });

  test('por local cuenta cada local de un pendiente con varios, de más a menos', () {
    expect(m.porLocal.entries.first.key, 'Sin local');
    expect(m.porLocal['IDV'], 2);
    expect(m.porLocal['AQUA'], 1);
  });

  test('carga de los próximos 7 días', () {
    expect(m.porDia, [1, 0, 1, 0, 0, 0, 0, 0]);
  });

  test('locales separados por comas', () {
    expect(pendienteDe('x', local: ' IDV ,AQUA,, ').locales, ['IDV', 'AQUA']);
    expect(unirLocales(['IDV', 'AQUA']), 'IDV, AQUA');
  });
}
