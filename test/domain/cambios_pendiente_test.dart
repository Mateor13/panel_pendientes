import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/domain/entities/bloqueo.dart';
import 'package:panel_pendientes/domain/entities/cambios_pendiente.dart';
import 'package:panel_pendientes/domain/entities/persona.dart';
import 'package:panel_pendientes/domain/entities/personal.dart';

import '../support/pendientes_de_prueba.dart';

void main() {
  final base = pendienteDe(
    'Pagar luz',
    fecha: DateTime(2026, 11, 20),
    hora: '09:00',
    bloqueo: const Bloqueo(motivo: 'Falta factura'),
  );

  test('sin cambios está vacío', () {
    expect(const CambiosPendiente().vacio, isTrue);
    expect(const CambiosPendiente(quitarFecha: true).vacio, isFalse);
    expect(const CambiosPendiente(notas: '').vacio, isFalse);
  });

  test('aplica nombre, notas, horas, etiquetas y prioridad', () {
    final p = const CambiosPendiente(
      tarea: ' Pagar la luz ',
      notas: 'Llamar antes',
      hora: '10:00',
      horaFin: '11:00',
      etiquetas: ['casa'],
      prioridad: 'Alta',
    ).aplicarA(base, Personal.base);
    expect(p.tarea, 'Pagar la luz');
    expect(p.notas, 'Llamar antes');
    expect(p.hora, '10:00');
    expect(p.horaFin, '11:00');
    expect(p.etiquetas, ['casa']);
    expect(p.prioridad, 'Alta');
    expect(p.fecha, DateTime(2026, 11, 20)); // lo demás no cambia
  });

  test('quitar fecha y bloqueo los deja en null', () {
    final p = const CambiosPendiente(quitarFecha: true, quitarBloqueo: true).aplicarA(base, Personal.base);
    expect(p.fecha, isNull);
    expect(p.bloqueo, isNull);
  });

  test('cambiar responsables recalcula grupo e involucradas', () {
    final p = const CambiosPendiente(responsables: [Persona.mateo, Persona.joss]).aplicarA(base, Personal.base);
    expect(p.responsables, ['Mateo', 'Joss']);
    expect(p.grupo, Personal.compartidas);
    expect(p.involucradas, ['Mateo', 'Joss']);
  });
}
