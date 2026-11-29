import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/domain/usecases/interpretar_dictado.dart';

import '../support/pendientes_de_prueba.dart';

void main() {
  // Miércoles 18 de noviembre de 2026, 12:00.
  final ahora = hoyDePrueba;
  const personal = ['Mateo', 'Joss', 'Ana'];
  ResultadoDictado leer(String t) => interpretarDictado(t, ahora, personas: personal);

  test('mañana a las 5 de la tarde', () {
    final r = leer('Llamar al DJ mañana a las 5 de la tarde');
    expect(r.tarea, 'Llamar al DJ');
    expect(r.fecha, DateTime(2026, 11, 19));
    expect(r.hora, '17:00');
  });

  test('quita «recuérdame» y entiende el día de la semana', () {
    final r = leer('recuérdame pagar las flores el viernes a las 10');
    expect(r.tarea, 'Pagar las flores');
    expect(r.fecha, DateTime(2026, 11, 20));
    expect(r.hora, '10:00');
  });

  test('día y mes, y media de la mañana, para una persona', () {
    final r = leer('Reunión con proveedores el 3 de diciembre a las 9 y media de la mañana para Joss');
    expect(r.tarea, 'Reunión con proveedores');
    expect(r.fecha, DateTime(2026, 12, 3));
    expect(r.hora, '09:30');
    expect(r.personas, ['Joss']);
  });

  test('pasado mañana y urgente', () {
    final r = leer('comprar globos pasado mañana, es urgente');
    expect(r.tarea, 'Comprar globos');
    expect(r.fecha, DateTime(2026, 11, 20));
    expect(r.urgente, isTrue);
  });

  test('en N días (con número o palabra)', () {
    expect(leer('revisar contrato en 3 días').fecha, DateTime(2026, 11, 21));
    expect(leer('revisar contrato dentro de dos semanas').fecha, DateTime(2026, 12, 2));
  });

  test('hoy al mediodía', () {
    final r = leer('enviar factura hoy al mediodía');
    expect(r.tarea, 'Enviar factura');
    expect(r.fecha, DateTime(2026, 11, 18));
    expect(r.hora, '12:00');
  });

  test('«el 15» ya pasó este mes: es el del mes siguiente; «a Ana» queda en la tarea', () {
    final r = leer('llamar a Ana el 15');
    expect(r.tarea, 'Llamar a Ana');
    expect(r.fecha, DateTime(2026, 12, 15));
    expect(r.personas, isEmpty);
  });

  test('la fecha al principio y «que viene»', () {
    final r = leer('el lunes que viene preparar inventario');
    expect(r.tarea, 'Preparar inventario');
    expect(r.fecha, DateTime(2026, 11, 23));
  });

  test('fecha con barras y hora con dos puntos', () {
    final r = leer('visitar el salón 25/12 a las 16:30');
    expect(r.tarea, 'Visitar el salón');
    expect(r.fecha, DateTime(2026, 12, 25));
    expect(r.hora, '16:30');
  });

  test('sin fecha ni hora', () {
    final r = leer('comprar mantel');
    expect(r.tarea, 'Comprar mantel');
    expect(r.fecha, isNull);
    expect(r.hora, '');
  });

  test('hora sin fecha: hoy si aún no pasa, si no mañana', () {
    expect(leer('llamar a las 8 de la noche').fecha, DateTime(2026, 11, 18));
    expect(leer('llamar a las 8 de la mañana').fecha, DateTime(2026, 11, 19));
    expect(leer('llamar a las 8 de la mañana').hora, '08:00');
  });

  test('«mañana por la mañana» es mañana, no dos veces', () {
    final r = leer('mañana por la mañana revisar luces');
    expect(r.tarea, 'Revisar luces');
    expect(r.fecha, DateTime(2026, 11, 19));
  });

  test('varias personas y sin tildes', () {
    final r = leer('crea una tarea para Mateo y Ana: degustacion de pasteles el jueves');
    expect(r.personas, ['Mateo', 'Ana']);
    expect(r.tarea, 'Degustacion de pasteles');
    expect(r.fecha, DateTime(2026, 11, 19));
  });

  test('menos cuarto y número en palabras', () {
    expect(leer('junta a las cinco menos cuarto').hora, '16:45');
    expect(leer('junta a la una').hora, '13:00');
    expect(leer('cierre a las 18 horas').hora, '18:00');
  });

  test('«el miércoles» dicho un miércoles es el de la semana siguiente', () {
    expect(leer('montaje el miércoles').fecha, DateTime(2026, 11, 25));
  });
}
