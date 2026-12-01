import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/domain/entities/persona.dart';
import 'package:panel_pendientes/domain/entities/personal.dart';
import 'package:panel_pendientes/domain/usecases/agrupar_pendientes.dart';

import '../support/pendientes_de_prueba.dart';

void main() {
  final lista = [
    pendienteDe('a', estado: 'Completada', prioridad: 'Bajo', local: 'IDV', grupo: 'Joss', etiquetas: ['logo']),
    pendienteDe('b', estado: 'En curso', prioridad: 'Alta', local: 'LDU', fecha: DateTime(2026, 11, 10)),
    pendienteDe('c', estado: 'No iniciada', prioridad: 'Medio', fecha: DateTime(2026, 11, 18)),
    pendienteDe('d', estado: '', prioridad: 'Alta', grupo: Personal.compartidas, fecha: DateTime(2026, 11, 20)),
    pendienteDe('e', estado: 'En curso', prioridad: 'Medio', fecha: DateTime(2026, 12, 30)),
  ];
  const estados = ['No iniciada', 'En curso', 'Bloqueada', 'Completada'];
  const personal = Personal([Persona.mateo, Persona.joss]);

  Map<String, List<String>> nombres(AgruparPor modo) => {
        for (final e in agruparPendientes(lista, modo, hoyDePrueba, estados: estados, personal: personal).entries)
          e.key: e.value.map((p) => p.tarea).toList(),
      };

  test('sin agrupar devuelve todo en un solo grupo', () {
    expect(nombres(AgruparPor.ninguno), {
      '': ['a', 'b', 'c', 'd', 'e']
    });
  });
  test('por estado usa el orden del panel y deja "Sin estado" al final', () {
    expect(nombres(AgruparPor.estado).keys.toList(), ['No iniciada', 'En curso', 'Completada', 'Sin estado']);
  });
  test('por persona: personal y luego Compartidas', () {
    expect(nombres(AgruparPor.persona).keys.toList(), ['Mateo', 'Joss', 'Compartidas']);
  });
  test('por prioridad: Alta, Medio, Bajo', () {
    expect(nombres(AgruparPor.prioridad).keys.toList(), ['Alta', 'Medio', 'Bajo']);
  });
  test('por fecha', () {
    expect(nombres(AgruparPor.fecha), {
      'Vencidos': ['b'],
      'Hoy': ['c'],
      'Próximos 7 días': ['d'],
      'Más adelante': ['e'],
      'Sin fecha': ['a'],
    });
  });
  test('por local y etiqueta dejan "Sin …" al final', () {
    expect(nombres(AgruparPor.local).keys.toList(), ['IDV', 'LDU', 'Sin local']);
    expect(nombres(AgruparPor.etiqueta).keys.toList(), ['#logo', 'Sin etiqueta']);
  });
}
