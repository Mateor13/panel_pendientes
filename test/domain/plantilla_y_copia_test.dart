import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/domain/entities/checklist_item.dart';
import 'package:panel_pendientes/domain/entities/nuevo_pendiente.dart';
import 'package:panel_pendientes/domain/entities/persona.dart';
import 'package:panel_pendientes/domain/entities/plantilla.dart';
import 'package:panel_pendientes/domain/entities/pendiente.dart';

import '../support/pendientes_de_prueba.dart';

void main() {
  group('Plantilla', () {
    test('ida y vuelta por JSON', () {
      const p = Plantilla(
        nombre: 'Pre-partido',
        tarea: 'Revisión',
        prioridad: 'Alta',
        responsables: ['Mateo'],
        locales: ['IDV'],
        notas: 'n',
        pasos: ['Probar POS', 'Contar cajas'],
        etiquetas: ['pos'],
      );
      final otra = Plantilla.desdeJson(p.toJson())!;
      expect(otra.toJson(), p.toJson());
    });

    test('datos inválidos se descartan sin romper', () {
      expect(Plantilla.desdeJson(5), isNull);
      expect(Plantilla.desdeJson({'nombre': '  '}), isNull);
      final p = Plantilla.desdeJson({
        'nombre': 'x',
        'pasos': [1, 'ok', null],
        'responsables': 'no'
      })!;
      expect(p.pasos, ['ok']);
      expect(p.responsables, isEmpty);
    });
  });

  group('NuevoPendiente', () {
    test('copiaDe conserva el contenido, borra el avance y no deja el estado "Completada"', () {
      final original = pendienteDe('Inventarios',
          estado: 'Completada',
          prioridad: 'Alta',
          local: 'LDU, IDV',
          fecha: DateTime(2026, 11, 22),
          etiquetas: ['bodega']);
      final conPasos = Pendiente(
        tarea: original.tarea,
        estado: original.estado,
        responsables: original.responsables,
        prioridad: original.prioridad,
        local: original.local,
        fecha: original.fecha,
        hora: '09:30',
        horaFin: '',
        notas: 'nota',
        hoja: 'MATEO',
        grupo: 'Mateo',
        etiquetas: original.etiquetas,
        checklist: const [ChecklistItem(texto: 'Contar', hecho: true)],
      );
      final copia = NuevoPendiente.copiaDe(conPasos, responsables: const [Persona.mateo], estadoInicial: 'No iniciada');
      expect(copia.tarea, 'Inventarios (copia)');
      expect(copia.estado, 'No iniciada');
      expect(copia.locales, ['LDU', 'IDV']);
      expect(copia.pasos, ['Contar']);
      expect(copia.etiquetas, ['bodega']);
      expect(copia.hora, '09:30');
    });

    test('dePlantilla usa la prioridad por defecto si la plantilla no trae una', () {
      const pl = Plantilla(nombre: 'x', pasos: ['a']);
      final n = NuevoPendiente.dePlantilla(pl,
          responsables: const [Persona.joss], estadoInicial: 'No iniciada', prioridadPorDefecto: 'Medio');
      expect([
        n.prioridad,
        n.estado,
        n.pasos
      ], [
        'Medio',
        'No iniciada',
        ['a']
      ]);
    });
  });

  group('Pendiente estancada', () {
    test('7+ días sin cambios, abierta y ya empezada', () {
      expect(pendienteDe('a', ultimoCambio: DateTime(2026, 11, 11)).estaEstancada(hoyDePrueba), isTrue);
      expect(pendienteDe('a', ultimoCambio: DateTime(2026, 11, 12)).estaEstancada(hoyDePrueba), isFalse);
      expect(pendienteDe('a', estado: 'No iniciada', ultimoCambio: DateTime(2026, 1, 1)).estaEstancada(hoyDePrueba),
          isFalse);
      expect(pendienteDe('a', estado: 'Completada', ultimoCambio: DateTime(2026, 1, 1)).estaEstancada(hoyDePrueba),
          isFalse);
      expect(pendienteDe('a').estaEstancada(hoyDePrueba), isFalse); // sin historial
    });
  });
}
