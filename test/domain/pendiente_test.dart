import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/domain/entities/pendiente.dart';
import 'package:panel_pendientes/domain/entities/persona.dart';

Pendiente _p({List<String> resp = const [], String hoja = 'MATEO', String estado = 'En curso', DateTime? fecha}) =>
    Pendiente(
      tarea: 'T',
      estado: estado,
      responsables: resp,
      prioridad: 'Medio',
      local: '',
      fecha: fecha,
      hora: '',
      horaFin: '',
      notas: '',
      hoja: hoja,
    );

void main() {
  group('Pendiente.grupo', () {
    test('Mateo y Joss juntos son compartidas', () {
      expect(_p(resp: ['Mateo Torres', 'Joss']).grupo, Grupo.compartidas);
    });
    test('Mateo con otra persona cuenta como Mateo', () {
      expect(_p(resp: ['Anais Olivares', 'Mateo']).grupo, Grupo.mateo);
    });
    test('sin Mateo ni Joss manda la pestaña', () {
      expect(_p(resp: ['Yordy'], hoja: 'JOSS').grupo, Grupo.joss);
      expect(_p(resp: [], hoja: 'MATEO').grupo, Grupo.mateo);
    });
  });

  group('Pendiente.perteneceA', () {
    test('las compartidas aparecen para los dos', () {
      final p = _p(resp: ['Mateo', 'Joss']);
      expect(p.perteneceA(Persona.mateo), isTrue);
      expect(p.perteneceA(Persona.joss), isTrue);
    });
    test('uno solo no aparece para el otro', () {
      final p = _p(resp: ['Joss']);
      expect(p.perteneceA(Persona.mateo), isFalse);
    });
  });

  group('Pendiente.estaVencida', () {
    final hoy = DateTime(2026, 11, 28);
    test('abierta con fecha pasada está vencida', () {
      expect(_p(fecha: DateTime(2026, 11, 20)).estaVencida(hoy), isTrue);
    });
    test('completada nunca está vencida', () {
      expect(_p(fecha: DateTime(2026, 11, 20), estado: 'Completada').estaVencida(hoy), isFalse);
    });
    test('sin fecha o de hoy no está vencida', () {
      expect(_p().estaVencida(hoy), isFalse);
      expect(_p(fecha: DateTime(2026, 11, 28)).estaVencida(hoy), isFalse);
    });
  });
}
