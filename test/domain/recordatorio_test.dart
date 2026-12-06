import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/domain/entities/recordatorio.dart';

import '../support/pendientes_de_prueba.dart';

void main() {
  // hoyDePrueba: miércoles 18 nov 2026, 12:00.
  final jueves = DateTime(2026, 11, 19);

  group('calcularRecordatorios', () {
    test('avisa la antelación elegida antes de la fecha y hora', () {
      final r = calcularRecordatorios(
        [pendienteDe('Llamar al DJ', fecha: jueves, hora: '17:00', local: 'IDV')],
        'Mateo',
        const Duration(hours: 24),
        hoyDePrueba,
      );
      expect(r, hasLength(1));
      expect(r.single.cuando, DateTime(2026, 11, 18, 17));
      expect(r.single.titulo, 'Llamar al DJ');
      expect(r.single.cuerpo, 'Mañana a las 17:00 · IDV');
    });

    test('sin hora se toma a las 9:00', () {
      final r = calcularRecordatorios(
          [pendienteDe('Flores', fecha: jueves)], 'Mateo', const Duration(hours: 1), hoyDePrueba);
      expect(r.single.cuando, DateTime(2026, 11, 19, 8));
      expect(r.single.cuerpo, 'Hoy (sin hora)');
    });

    test('solo los abiertos de esa persona, con fecha y cuyo aviso aún no pasó', () {
      final r = calcularRecordatorios(
        [
          pendienteDe('De Joss', fecha: jueves, grupo: 'Joss', involucradas: ['Joss']),
          pendienteDe('Hecho', fecha: jueves, estado: 'Completada'),
          pendienteDe('Sin fecha'),
          pendienteDe('Ya pasó el aviso', fecha: jueves, hora: '10:00'), // 24 h antes = hoy 10:00
          pendienteDe('Compartido', fecha: jueves, hora: '18:00', grupo: 'Compartidas', involucradas: ['Joss', 'Mateo']),
        ],
        'Mateo',
        const Duration(hours: 24),
        hoyDePrueba,
      );
      expect(r.map((x) => x.titulo), ['Compartido']);
    });

    test('ordenados por cuándo suenan y como mucho el máximo, con ids distintos', () {
      final lista = [
        for (var i = 5; i >= 1; i--) pendienteDe('P$i', fecha: DateTime(2026, 11, 20 + i)),
      ];
      final r = calcularRecordatorios(lista, 'Mateo', const Duration(hours: 48), hoyDePrueba, maximo: 3);
      expect(r.map((x) => x.titulo), ['P1', 'P2', 'P3']);
      expect(r.map((x) => x.id).toSet(), hasLength(3));
    });
  });

  test('describirAntelacion', () {
    expect(describirAntelacion(const Duration(hours: 1)), '1 hora antes');
    expect(describirAntelacion(const Duration(hours: 24)), '24 horas antes');
    expect(describirAntelacion(const Duration(hours: 48)), '48 horas antes');
    expect(describirAntelacion(const Duration(days: 3)), '3 días antes');
    expect(describirAntelacion(const Duration(minutes: 30)), '30 minutos antes');
    expect(describirAntelacion(const Duration(hours: 5)), '5 horas antes');
  });

  test('personalizado = cualquier antelación fuera de las tres fijas', () {
    expect(const AjusteRecordatorio(antelacion: Duration(hours: 24)).esPersonalizado, isFalse);
    expect(const AjusteRecordatorio(antelacion: Duration(days: 3)).esPersonalizado, isTrue);
  });
}
