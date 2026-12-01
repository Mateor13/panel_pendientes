import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/data/models/pendiente_mapper.dart';

void main() {
  test('convierte el JSON de "leer" en un panel', () {
    final panel = PendienteMapper.panel({
      'tareas': [
        {
          'tarea': 'Revisar PinPads',
          'estado': 'En curso',
          'responsables': ['Mateo'],
          'prioridad': 'Alta',
          'local': 'LDU',
          'fecha': '2026-12-02',
          'hora': '10:00',
          'horaFin': '',
          'notas': '',
          'checklist': [
            {'t': 'Llamar', 'ok': true},
            {'t': 'Instalar', 'ok': false},
          ],
          'etiquetas': ['pos'],
          'comentarios': [
            {'u': 'Joss', 't': 'Listo', 'f': '2026-11-28T16:00'},
          ],
        },
      ],
      'config': {
        'EQUIPO DINAMITA': {
          'estados': ['No iniciada', 'En curso'],
          'prioridades': ['Alta'],
          'locales': ['LDU'],
        },
      },
    });
    final p = panel.pendientes.single;
    expect(p.fecha, DateTime(2026, 12, 2));
    expect(p.pasosHechos, 1);
    expect(p.comentarios.single.autor, 'Joss');
    expect(panel.configuracion.opciones.estados, ['No iniciada', 'En curso']);
    expect(p.grupo, 'Mateo');
  });

  test('usa la lista de personal que manda el panel', () {
    final panel = PendienteMapper.panel({
      'personal': ['Mateo', 'Joss', 'Ana'],
      'tareas': [
        {
          'tarea': 'A',
          'responsables': ['Ana'],
        },
        {
          'tarea': 'B',
          'responsables': ['Ana', 'Joss'],
        },
      ],
      'config': {},
    });
    expect(panel.personal.nombres, ['Mateo', 'Joss', 'Ana']);
    expect(panel.pendientes.map((p) => p.grupo), ['Ana', 'Compartidas']);
    expect(panel.pendientes[1].involucradas, ['Ana', 'Joss']);
  });

  test('sin lista de personal (panel antiguo) usa Mateo y Joss', () {
    final panel = PendienteMapper.panel({'tareas': [], 'config': {}});
    expect(panel.personal.nombres, ['Mateo', 'Joss']);
  });

  test('tolera campos vacíos o ausentes', () {
    final p = PendienteMapper.pendiente({'tarea': 'X', 'fecha': ''});
    expect(p.fecha, isNull);
    expect(p.checklist, isEmpty);
    expect(p.responsables, isEmpty);
  });

  test('el grupo sale de los responsables; un "hoja" que mande un Apps Script anterior se ignora', () {
    final panel = PendienteMapper.panel({
      'personal': ['Mateo', 'Joss'],
      'tareas': [
        {
          'tarea': 'De Joss',
          'responsables': ['Joss'],
          'hoja': 'MATEO'
        },
        {
          'tarea': 'De afuera',
          'responsables': ['Yordy'],
          'hoja': 'JOSS'
        },
      ],
      'config': {
        'EQUIPO DINAMITA': {
          'estados': ['No iniciada', 'AGENDADO'],
          'prioridades': ['Alta'],
          'locales': ['IDV'],
        },
      },
    });
    expect(panel.pendientes.map((p) => p.grupo), ['Joss', 'Compartidas']);
    // Sin "listas" (Apps Script anterior), las opciones salen de config.
    expect(panel.configuracion.opciones.estados, ['No iniciada', 'AGENDADO']);
  });
}
