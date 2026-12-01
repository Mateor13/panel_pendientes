import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/domain/entities/bloqueo.dart';
import 'package:panel_pendientes/domain/entities/persona.dart';
import 'package:panel_pendientes/domain/entities/personal.dart';
import 'package:panel_pendientes/domain/usecases/calcular_resumen_hoy.dart';

import '../support/pendientes_de_prueba.dart';

const _personal = Personal([Persona.mateo, Persona.joss]);

List<String> _t(Iterable<dynamic> l) => l.map<String>((p) => p.tarea as String).toList();

void main() {
  final todos = [
    pendienteDe('vencida', fecha: DateTime(2026, 11, 10)),
    pendienteDe('vencida vieja', fecha: DateTime(2026, 10, 1)),
    pendienteDe('hoy tarde', fecha: DateTime(2026, 11, 18), hora: '15:00'),
    pendienteDe('hoy temprano', fecha: DateTime(2026, 11, 18), hora: '08:00'),
    pendienteDe('hoy sin hora', fecha: DateTime(2026, 11, 18)),
    pendienteDe('alta sin fecha', prioridad: 'Alta'),
    pendienteDe('media sin fecha'),
    pendienteDe('estancada', fecha: DateTime(2026, 11, 30), ultimoCambio: DateTime(2026, 11, 5)),
    pendienteDe('reciente', fecha: DateTime(2026, 11, 30), ultimoCambio: DateTime(2026, 11, 17)),
    pendienteDe('no iniciada vieja', estado: 'No iniciada', ultimoCambio: DateTime(2026, 9, 1)),
    pendienteDe('hecha', estado: 'Completada', ultimoCambio: DateTime(2026, 11, 16)),
    pendienteDe('hecha hace mucho', estado: 'Completada', ultimoCambio: DateTime(2026, 10, 1)),
    pendienteDe('espera', estado: 'Bloqueada', bloqueo: const Bloqueo(dependeDe: 'hecha')),
    pendienteDe('espera abierta', estado: 'Bloqueada', bloqueo: const Bloqueo(dependeDe: 'estancada')),
  ];
  final r = calcularResumenHoy(todos, todos, hoyDePrueba, _personal);

  test('vencidos: el más viejo primero y solo abiertos', () {
    expect(_t(r.vencidos), ['vencida vieja', 'vencida']);
  });
  test('para hoy: por hora y sin hora al final', () {
    expect(_t(r.paraHoy), ['hoy temprano', 'hoy tarde', 'hoy sin hora']);
  });
  test('prioridad alta sin fecha', () {
    expect(_t(r.altaSinFecha), ['alta sin fecha']);
  });
  test('estancados: 7+ días, no cuenta "No iniciada" ni lo vencido', () {
    expect(_t(r.estancados), ['estancada']);
  });
  test('listos para retomar: la dependencia ya terminó', () {
    expect(_t(r.paraRetomar), ['espera']);
  });
  test('cifras de la semana', () {
    expect(r.completadosSemana, 1);
    expect(r.atrasados, 2);
    expect(r.abiertos, todos.where((p) => p.estaAbierta).length);
  });
  test('carga por persona cuenta abiertos', () {
    expect(r.cargaPorPersona['Mateo'], r.abiertos);
    expect(r.cargaPorPersona['Joss'], 0);
  });
  test('sin urgencias cuando no hay nada', () {
    final vacio =
        calcularResumenHoy([pendienteDe('tranquila', fecha: DateTime(2026, 12, 31))], const [], hoyDePrueba, _personal);
    expect(vacio.sinUrgencias, isTrue);
  });
  test('niveles de carga', () {
    expect([nivelDeCarga(0), nivelDeCarga(5), nivelDeCarga(6), nivelDeCarga(10), nivelDeCarga(11)],
        [NivelCarga.ligera, NivelCarga.ligera, NivelCarga.media, NivelCarga.media, NivelCarga.alta]);
  });
}
