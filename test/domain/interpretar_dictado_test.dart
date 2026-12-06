import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/domain/usecases/interpretar_dictado.dart';

import '../support/pendientes_de_prueba.dart';

void main() {
  // Miércoles 18 de noviembre de 2026, 12:00.
  final ahora = hoyDePrueba;
  const personal = ['Mateo', 'Joss', 'Ana'];
  ResultadoDictado leer(String t) =>
      interpretarDictado(t, ahora, personas: personal, yo: 'Mateo', locales: const ['AQUA', 'IDV', 'Casa Blanca']);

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

  group('como lo escribe el dictado de Android', () {
    test('«p. m.» con espacios especiales y el nombre mal escrito', () {
      final r = leer('Llamar al DJ mañana a las 5:00\u00a0p.\u00a0m. para Jos');
      expect(r.tarea, 'Llamar al DJ');
      expect(r.fecha, DateTime(2026, 11, 19));
      expect(r.hora, '17:00');
      expect(r.personas, ['Joss']);
    });

    test('nombres que suenan igual', () {
      expect(leer('revisar luces para Yos').personas, ['Joss']);
      expect(leer('revisar luces para ana').personas, ['Ana']);
      // «Mario» no se confunde con «María» si los dos están en el personal.
      expect(interpretarDictado('llamar para Mario', ahora, personas: ['María', 'Mario']).personas, ['Mario']);
      expect(clavePronunciacion('Vanessa'), clavePronunciacion('Banesa'));
    });
  });

  group('horas', () {
    test('minutos dichos como «y 20» o «y cuarenta y cinco»', () {
      final r = leer('reunión a las 3 y 20');
      expect(r.tarea, 'Reunión');
      expect(r.hora, '15:20');
      expect(leer('llamar a las 9 y cuarenta y cinco').hora, '09:45');
      expect(leer('preparar mesas a las once y media').hora, '11:30');
    });

    test('«12 de la noche» es medianoche y «de la madrugada» es de mañana', () {
      expect(leer('cena a las 12 de la noche').hora, '00:00');
      expect(leer('cena a las 12 del día').hora, '12:00');
      expect(leer('salida a las 3 de la madrugada').hora, '03:00');
    });

    test('rango: se toma el inicio', () {
      final r = leer('evento de 3 a 5 de la tarde');
      expect(r.tarea, 'Evento');
      expect(r.hora, '15:00');
      expect(leer('montaje desde las 10 hasta las 12').hora, '10:00');
      expect(leer('brindis de 11 a 1 de la tarde').hora, '11:00');
    });

    test('hora con el período pero sin «a las»', () {
      final r = leer('decoración 8 de la noche');
      expect(r.tarea, 'Decoración');
      expect(r.hora, '20:00');
      expect(leer('cierre 5 pm').hora, '17:00');
    });

    test('relativa: «en media hora», «en dos horas» (redondeada a 5 minutos)', () {
      final r = interpretarDictado('llamar a Joss en media hora', DateTime(2026, 11, 18, 12, 3));
      expect(r.tarea, 'Llamar a Joss');
      expect(r.fecha, DateTime(2026, 11, 18));
      expect(r.hora, '12:35');
      expect(interpretarDictado('confirmar catering en 2 horas', DateTime(2026, 11, 18, 23)).fecha,
          DateTime(2026, 11, 19));
    });

    test('«las 50 invitaciones» no es una hora', () {
      final r = leer('imprimir las 50 invitaciones');
      expect(r.tarea, 'Imprimir las 50 invitaciones');
      expect(r.hora, '');
    });
  });

  group('fechas', () {
    test('día de la semana con número y mes', () {
      final r = leer('montaje el lunes 7 de diciembre');
      expect(r.tarea, 'Montaje');
      expect(r.fecha, DateTime(2026, 12, 7));
    });

    test('«el martes de la próxima semana» y «la otra semana»', () {
      expect(leer('entregar sillas el martes de la próxima semana').fecha, DateTime(2026, 11, 24));
      expect(leer('entregar sillas la otra semana').fecha, DateTime(2026, 11, 23));
    });

    test('«esta tarde» es hoy, no mañana', () {
      final r = leer('recuérdame que tengo que pagar las flores esta tarde');
      expect(r.tarea, 'Pagar las flores');
      expect(r.fecha, DateTime(2026, 11, 18));
      expect(leer('llamar esta mañana').fecha, DateTime(2026, 11, 18));
    });

    test('fin de semana, fin de mes y el mes que viene', () {
      expect(leer('comprar globos el fin de semana').fecha, DateTime(2026, 11, 21));
      expect(leer('pagar arriendo a fin de mes').fecha, DateTime(2026, 11, 30));
      expect(leer('renovar contrato el 5 del mes que viene').fecha, DateTime(2026, 12, 5));
      expect(leer('inventario en un mes').fecha, DateTime(2026, 12, 18));
    });

    test('«el primero de», «setiembre» y «el día 3»', () {
      expect(leer('revisión el primero de diciembre').fecha, DateTime(2026, 12, 1));
      final r = leer('pedido para el 15 de setiembre');
      expect(r.tarea, 'Pedido');
      expect(r.fecha, DateTime(2027, 9, 15));
      expect(leer('pagar el día 3').fecha, DateTime(2026, 12, 3));
    });
  });

  group('personas', () {
    test('«para mí» es quien dicta, y se combina con otros', () {
      final r = leer('enviar fotos para mí y para Joss mañana');
      expect(r.tarea, 'Enviar fotos');
      expect(r.personas, ['Mateo', 'Joss']);
    });

    test('«para mi mamá» no es una persona del personal', () {
      final r = leer('comprar regalo para mi mamá');
      expect(r.personas, isEmpty);
      expect(r.tarea, 'Comprar regalo para mi mamá');
    });

    test('«asignado a» y «a cargo de»', () {
      expect(leer('limpiar bodega asignado a Ana').personas, ['Ana']);
      expect(leer('limpiar bodega a cargo de Joss').personas, ['Joss']);
    });
  });

  group('prioridad', () {
    test('«no es urgente» es baja, no alta', () {
      final r = leer('comprar globos el fin de semana, no es urgente');
      expect(r.tarea, 'Comprar globos');
      expect(r.prioridad, PrioridadDictado.baja);
      expect(r.urgente, isFalse);
    });

    test('alta y media', () {
      expect(leer('llamar al banco cuanto antes').prioridad, PrioridadDictado.alta);
      expect(leer('llamar al banco, prioridad media').prioridad, PrioridadDictado.media);
      expect(leer('llamar al banco').prioridad, PrioridadDictado.ninguna);
    });
  });

  group('locales', () {
    test('por nombre, deletreado o como lo escribe el dictado', () {
      final r = leer('cotizar en Aqua el viernes por favor');
      expect(r.tarea, 'Cotizar');
      expect(r.locales, ['AQUA']);
      expect(leer('cotizar en agua el viernes').locales, ['AQUA']);
      expect(leer('revisar sonido en el local i d v').locales, ['IDV']);
      expect(leer('pintar paredes en Casa Blanca').locales, ['Casa Blanca']);
    });

    test('sin local no se inventa', () {
      expect(leer('comprar agua para el evento').locales, isEmpty);
    });
  });

  group('órdenes y muletillas', () {
    test('se quitan al principio y al final', () {
      final r = leer('oye agenda una reunión con proveedores el jueves a las 10 de la mañana en el local IDV, es urgente');
      expect(r.tarea, 'Reunión con proveedores');
      expect(r.hora, '10:00');
      expect(r.locales, ['IDV']);
      expect(r.urgente, isTrue);
      expect(leer('recuérdame mañana que tengo que llamar a la florista').tarea, 'Llamar a la florista');
    });

    test('«pon» sin «un pendiente» es parte de la tarea', () {
      expect(leer('pon la mesa a las 10').tarea, 'Pon la mesa');
    });
  });
}
