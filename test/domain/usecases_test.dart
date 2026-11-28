import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/core/errors/app_exception.dart';
import 'package:panel_pendientes/domain/entities/cambios_pendiente.dart';
import 'package:panel_pendientes/domain/entities/checklist_item.dart';
import 'package:panel_pendientes/domain/entities/nuevo_pendiente.dart';
import 'package:panel_pendientes/domain/entities/pendiente.dart';
import 'package:panel_pendientes/domain/entities/persona.dart';
import 'package:panel_pendientes/domain/repositories/pendientes_escritura.dart';
import 'package:panel_pendientes/domain/usecases/agregar_pendiente.dart';
import 'package:panel_pendientes/domain/usecases/alternar_paso.dart';
import 'package:panel_pendientes/domain/usecases/comentar_pendiente.dart';
import 'package:panel_pendientes/domain/usecases/pendientes_del_dia.dart';

class _EscrituraFalsa implements PendientesEscritura {
  final llamadas = <String>[];
  CambiosPendiente? ultimosCambios;

  @override
  Future<void> agregar(NuevoPendiente nuevo, Persona actor) async => llamadas.add('agregar');
  @override
  Future<void> actualizar(String tarea, CambiosPendiente cambios, Persona actor) async {
    llamadas.add('actualizar');
    ultimosCambios = cambios;
  }

  @override
  Future<void> comentar(String tarea, String texto, Persona autor) async => llamadas.add('comentar');
}

Pendiente _p(String tarea, {DateTime? fecha, String hora = '', List<ChecklistItem> checklist = const []}) => Pendiente(
      tarea: tarea,
      estado: 'En curso',
      responsables: const ['Mateo'],
      prioridad: 'Medio',
      local: '',
      fecha: fecha,
      hora: hora,
      horaFin: '',
      notas: '',
      hoja: 'MATEO',
      checklist: checklist,
    );

void main() {
  test('AgregarPendiente rechaza nombre vacío y sin responsables', () {
    final caso = AgregarPendiente(_EscrituraFalsa());
    expect(
      () => caso(const NuevoPendiente(tarea: '  ', estado: 'x', prioridad: 'x', responsables: [Persona.mateo]), Persona.mateo),
      throwsA(isA<AppException>()),
    );
    expect(
      () => caso(const NuevoPendiente(tarea: 'A', estado: 'x', prioridad: 'x', responsables: []), Persona.mateo),
      throwsA(isA<AppException>()),
    );
  });

  test('ComentarPendiente rechaza texto vacío', () {
    final caso = ComentarPendiente(_EscrituraFalsa());
    expect(() => caso('A', '   ', Persona.joss), throwsA(isA<AppException>()));
  });

  test('AlternarPaso invierte solo el paso pedido', () async {
    final escritura = _EscrituraFalsa();
    final p = _p('A', checklist: const [
      ChecklistItem(texto: 'uno', hecho: false),
      ChecklistItem(texto: 'dos', hecho: true),
    ]);
    final nueva = await AlternarPaso(escritura)(p, 0, Persona.mateo);
    expect(nueva.map((x) => x.hecho), [true, true]);
    expect(escritura.ultimosCambios!.checklist!.length, 2);
  });

  test('AlternarPaso falla con un índice inexistente', () {
    expect(() => AlternarPaso(_EscrituraFalsa())(_p('A'), 3, Persona.mateo), throwsA(isA<AppException>()));
  });

  test('pendientesDelDia filtra por día y ordena por hora', () {
    final dia = DateTime(2026, 12, 2);
    final lista = [
      _p('sin hora', fecha: dia),
      _p('tarde', fecha: dia, hora: '15:00'),
      _p('temprano', fecha: dia, hora: '08:00'),
      _p('otro día', fecha: DateTime(2026, 12, 3)),
    ];
    expect(pendientesDelDia(lista, dia).map((p) => p.tarea), ['temprano', 'tarde', 'sin hora']);
  });
}
