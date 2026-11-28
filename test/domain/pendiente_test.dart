import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/domain/entities/pendiente.dart';
import 'package:panel_pendientes/domain/entities/persona.dart';
import 'package:panel_pendientes/domain/entities/personal.dart';

const _personal = Personal([Persona.mateo, Persona.joss, Persona('Ana')]);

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
      grupo: _personal.grupoDe(resp, hoja),
      involucradas: _personal.involucradas(resp).map((p) => p.nombre).toList(),
    );

void main() {
  group('Personal.grupoDe', () {
    test('dos del personal juntas son compartidas', () {
      expect(_p(resp: ['Mateo Torres', 'Joss']).grupo, Personal.compartidas);
      expect(_p(resp: ['Ana', 'Mateo']).grupo, Personal.compartidas);
    });
    test('una del personal con otra persona externa es de ella', () {
      expect(_p(resp: ['Anais Olivares', 'Mateo']).grupo, 'Mateo');
    });
    test('"Anais" no se confunde con "Ana"', () {
      expect(_p(resp: ['Anais Olivares'], hoja: 'JOSS').grupo, 'Joss');
    });
    test('sin nadie del personal manda la pestaña', () {
      expect(_p(resp: ['Yordy'], hoja: 'JOSS').grupo, 'Joss');
      expect(_p(resp: ['Yordy'], hoja: 'ANA').grupo, 'Ana');
      expect(_p(resp: [], hoja: 'EQUIPO DINAMITA').grupo, Personal.compartidas);
    });
  });

  group('Personal.hojaPara', () {
    test('una persona va a su pestaña; varias, al equipo', () {
      expect(_personal.hojaPara([Persona.mateo]), 'MATEO');
      expect(_personal.hojaPara([const Persona('Ana')]), 'ANA');
      expect(_personal.hojaPara([Persona.mateo, const Persona('Ana')]), 'EQUIPO DINAMITA');
    });
  });

  group('Pendiente.perteneceA', () {
    test('las compartidas aparecen para quienes participan', () {
      final p = _p(resp: ['Mateo', 'Ana']);
      expect(p.perteneceA('Mateo'), isTrue);
      expect(p.perteneceA('Ana'), isTrue);
      expect(p.perteneceA('Joss'), isFalse);
    });
    test('uno solo no aparece para otro', () {
      expect(_p(resp: ['Joss']).perteneceA('Mateo'), isFalse);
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
