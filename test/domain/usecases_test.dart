import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/core/errors/app_exception.dart';
import 'package:panel_pendientes/domain/entities/cambios_pendiente.dart';
import 'package:panel_pendientes/domain/entities/checklist_item.dart';
import 'package:panel_pendientes/domain/entities/nuevo_pendiente.dart';
import 'package:panel_pendientes/domain/entities/pendiente.dart';
import 'package:panel_pendientes/domain/entities/persona.dart';
import 'package:panel_pendientes/domain/repositories/pendientes_escritura.dart';
import 'package:panel_pendientes/domain/repositories/personal_repository.dart';
import 'package:panel_pendientes/domain/usecases/agregar_persona.dart';
import 'package:panel_pendientes/domain/usecases/quitar_persona.dart';
import 'package:panel_pendientes/domain/usecases/agregar_pendiente.dart';
import 'package:panel_pendientes/domain/usecases/alternar_paso.dart';
import 'package:panel_pendientes/domain/usecases/comentar_pendiente.dart';
import 'package:panel_pendientes/domain/usecases/pendientes_del_dia.dart';

class _EscrituraFalsa implements PendientesEscritura {
  final llamadas = <String>[];
  CambiosPendiente? ultimosCambios;

  @override
  Future<Pendiente?> agregar(NuevoPendiente nuevo, Persona actor) async {
    llamadas.add('agregar');
    return null;
  }

  @override
  Future<Pendiente?> actualizar(String tarea, CambiosPendiente cambios, Persona actor) async {
    llamadas.add('actualizar');
    ultimosCambios = cambios;
    return null;
  }

  @override
  Future<Pendiente?> comentar(String tarea, String texto, Persona autor) async {
    llamadas.add('comentar');
    return null;
  }

  @override
  Future<Map<String, String>> actualizarVarios(Map<String, CambiosPendiente> cambios, Persona actor) async => const {};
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
      grupo: 'Mateo',
      involucradas: const ['Mateo'],
      checklist: checklist,
    );

void main() {
  personalTests();
  test('AgregarPendiente rechaza nombre vacío y sin responsables', () {
    final caso = AgregarPendiente(_EscrituraFalsa());
    expect(
      () => caso(
          const NuevoPendiente(tarea: '  ', estado: 'x', prioridad: 'x', responsables: [Persona.mateo]), Persona.mateo),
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

class _PersonalFalso implements PersonalRepository {
  final llamadas = <String>[];

  @override
  Future<List<Persona>> agregarPersona(String nombre, {String correo = ''}) async {
    llamadas.add('agregar:$nombre');
    return [Persona.mateo, Persona.joss, Persona(nombre)];
  }

  @override
  Future<List<Persona>> quitarPersona(String nombre) async {
    llamadas.add('quitar:$nombre');
    return Persona.base;
  }
}

void personalTests() {
  test('AgregarPersona valida el nombre y limpia espacios', () async {
    final repo = _PersonalFalso();
    final caso = AgregarPersona(repo);
    expect(() => caso('A'), throwsA(isA<AppException>()));
    expect(() => caso('Ana123'), throwsA(isA<AppException>()));
    final lista = await caso('  Ana   María ');
    expect(lista.last.nombre, 'Ana María');
    expect(repo.llamadas, ['agregar:Ana María']);
  });

  test('QuitarPersona no deja quitar a Mateo ni a Joss', () async {
    final repo = _PersonalFalso();
    final caso = QuitarPersona(repo);
    expect(() => caso(Persona.mateo), throwsA(isA<AppException>()));
    await caso(const Persona('Ana'));
    expect(repo.llamadas, ['quitar:Ana']);
  });
}
