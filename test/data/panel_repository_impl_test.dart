import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/data/datasources/panel_remote_datasource.dart';
import 'package:panel_pendientes/data/repositories/panel_repository_impl.dart';
import 'package:panel_pendientes/domain/entities/cambios_pendiente.dart';
import 'package:panel_pendientes/domain/entities/checklist_item.dart';
import 'package:panel_pendientes/domain/entities/configuracion.dart';
import 'package:panel_pendientes/domain/entities/nuevo_pendiente.dart';
import 'package:panel_pendientes/domain/entities/persona.dart';

class _RemotoFalso implements PanelRemoteDataSource {
  Map<String, dynamic>? ultimoAgregar;
  Map<String, dynamic>? ultimoActualizar;

  @override
  Future<Map<String, dynamic>> leer() async => {'tareas': [], 'config': {}};
  @override
  Map<String, dynamic>? ultimoVarios;

  /// Lo que responde el panel a las escrituras (el pendiente como quedó).
  Map<String, dynamic> respuesta = const {};

  @override
  Future<Map<String, dynamic>> agregar(Map<String, dynamic> datos) async {
    ultimoAgregar = datos;
    return respuesta;
  }

  @override
  Future<Map<String, dynamic>> actualizar(Map<String, dynamic> datos) async {
    ultimoActualizar = datos;
    return respuesta;
  }

  @override
  Future<Map<String, dynamic>> actualizarVarios(Map<String, dynamic> datos) async {
    ultimoVarios = datos;
    return {
      'resultados': [
        {'ok': true},
        {'ok': false, 'error': 'No encontré esa tarea'},
      ],
    };
  }

  @override
  Future<Map<String, dynamic>> comentar(Map<String, dynamic> datos) async => respuesta;
  @override
  Future<List<String>> agregarPersona(Map<String, dynamic> datos) async => ['Mateo', 'Joss', '${datos['nombre']}'];
  @override
  Future<List<String>> quitarPersona(String nombre) async => ['Mateo', 'Joss'];

  Map<String, dynamic>? ultimasOpciones;
  Map<String, dynamic>? ultimosAjustes;

  @override
  Future<Map<String, dynamic>> guardarListas(Map<String, dynamic> datos) async {
    ultimasOpciones = datos;
    return {'pendientesCambiados': 3};
  }

  @override
  Future<Map<String, dynamic>> leerAjustes() async => {
        'ajustes': {
          'correos': {'Mateo': 'm@x.com'},
          'semanal': true,
          'dia': 0,
          'horaSemanal': 18,
          'hora': 7,
        },
        'personal': ['Mateo', 'Joss'],
      };
  @override
  Future<Map<String, dynamic>> guardarAjustes(Map<String, dynamic> datos) async {
    ultimosAjustes = datos;
    return {
      'ajustes': datos,
      'personal': ['Mateo', 'Joss']
    };
  }

  @override
  Future<Map<String, dynamic>> enviarResumenSemanal() async => {'enviados': 2};
}

void main() {
  test('agregar envía el formato que espera el panel', () async {
    final remoto = _RemotoFalso();
    await PanelRepositoryImpl(remoto).agregar(
      NuevoPendiente(
        tarea: ' Pagar luz ',
        estado: 'No iniciada',
        prioridad: 'Medio',
        responsables: const [Persona.mateo],
        fecha: DateTime(2026, 12, 2),
        hora: '09:30',
      ),
      Persona.mateo,
    );
    expect(remoto.ultimoAgregar!['tarea'], 'Pagar luz');
    expect(remoto.ultimoAgregar!['fecha'], '2026-12-02');
    expect(remoto.ultimoAgregar!.containsKey('hoja'), isFalse); // la hoja la decide el panel
    expect(remoto.ultimoAgregar!['actor'], 'Mateo');
  });

  test('actualizar solo envía los campos con cambios', () async {
    final remoto = _RemotoFalso();
    await PanelRepositoryImpl(remoto).actualizar(
      'Logo',
      const CambiosPendiente(checklist: [ChecklistItem(texto: 'Boceto', hecho: true)]),
      Persona.joss,
    );
    expect(remoto.ultimoActualizar!['original'], 'Logo');
    expect(remoto.ultimoActualizar!['cambios'], {
      'checklist': [
        {'t': 'Boceto', 'ok': true},
      ],
    });
  });

  test('agregar y quitar personal devuelve la lista actualizada', () async {
    final repo = PanelRepositoryImpl(_RemotoFalso());
    expect((await repo.agregarPersona('Ana')).map((p) => p.nombre), ['Mateo', 'Joss', 'Ana']);
    expect((await repo.quitarPersona('Ana')).map((p) => p.nombre), ['Mateo', 'Joss']);
  });

  test('actualizar manda nombre, notas, horas, etiquetas y quita fecha y bloqueo', () async {
    final remoto = _RemotoFalso();
    await PanelRepositoryImpl(remoto).actualizar(
      'Pagar luz',
      const CambiosPendiente(
        tarea: ' Pagar la luz ',
        notas: 'Línea 1\nLínea 2',
        hora: '09:00',
        horaFin: '10:00',
        etiquetas: ['casa'],
        quitarFecha: true,
        quitarBloqueo: true,
      ),
      Persona.mateo,
    );
    final c = remoto.ultimoActualizar!['cambios'] as Map;
    expect(c['tarea'], 'Pagar la luz');
    expect(c['notas'], 'Línea 1\nLínea 2');
    expect(c['hora'], '09:00');
    expect(c['horaFin'], '10:00');
    expect(c['etiquetas'], ['casa']);
    expect(c['fecha'], '');
    expect(c.containsKey('bloqueo'), isTrue);
    expect(c['bloqueo'], isNull);
  });

  test('avisos: el domingo del panel (0) es DateTime.sunday y vuelve como 0', () async {
    final remoto = _RemotoFalso();
    final repo = PanelRepositoryImpl(remoto);
    final a = await repo.leerAvisos();
    expect(a.dia, DateTime.sunday);
    expect(a.horaSemanal, 18);
    expect(a.semanal, isTrue);
    expect(a.correos, {'Mateo': 'm@x.com', 'Joss': ''});
    await repo.guardarAvisos(a.copyWith(dia: DateTime.friday));
    expect(remoto.ultimosAjustes!['dia'], 5);
    await repo.guardarAvisos(a);
    expect(remoto.ultimosAjustes!['dia'], 0);
    expect(await repo.enviarResumenSemanal(), 2);
  });

  test('las escrituras devuelven el pendiente que manda el panel', () async {
    final remoto = _RemotoFalso()
      ..respuesta = {
        'pendiente': {
          'tarea': 'Pagar luz',
          'estado': 'Completada',
          'responsables': ['Mateo', 'Joss'],
          'prioridad': 'Alta',
          'local': 'IDV',
          'fecha': '2026-12-02',
          'hora': '',
          'horaFin': '',
          'notas': '',
          'hoja': 'EQUIPO DINAMITA',
        },
      };
    final repo = PanelRepositoryImpl(remoto);
    final p = await repo.actualizar('Pagar luz', const CambiosPendiente(estado: 'Completada'), Persona.mateo);
    expect(p!.estado, 'Completada');
    expect(p.fecha, DateTime(2026, 12, 2));
    expect(p.grupo, 'Compartidas'); // se calcula con el personal
    remoto.respuesta = const {};
    expect(await repo.comentar('Pagar luz', 'hola', Persona.mateo), isNull); // Apps Script anterior
  });

  test('actualizarVarios manda una sola petición y devuelve los errores por tarea', () async {
    final remoto = _RemotoFalso();
    final errores = await PanelRepositoryImpl(remoto).actualizarVarios(
      {'Pagar luz': const CambiosPendiente(prioridad: 'Alta'), 'Otra': const CambiosPendiente(prioridad: 'Alta')},
      Persona.mateo,
    );
    expect((remoto.ultimoVarios!['lista'] as List).length, 2);
    expect(remoto.ultimoVarios!['actor'], 'Mateo');
    expect(errores, {'Otra': 'No encontré esa tarea'});
  });

  test('guardarListas manda las listas en orden y los renombres por tipo', () async {
    final remoto = _RemotoFalso();
    final n = await PanelRepositoryImpl(remoto).guardarListas(
      const OpcionesHoja(estados: ['No iniciada', 'Bloqueada', 'Completada'], prioridades: ['Media'], locales: ['IDV']),
      renombres: const [Renombre(TipoOpcion.prioridades, 'Medio', 'Media')],
    );
    expect(n, 3);
    expect(remoto.ultimasOpciones!['prioridades'], ['Media']);
    expect(remoto.ultimasOpciones!['renombrar'], [
      {'tipo': 'prioridades', 'de': 'Medio', 'a': 'Media'},
    ]);
  });

  test('el panel manda las listas y los estados protegidos; uno anterior no (se usan las del equipo)', () async {
    final remoto = _RemotoFalso();
    final viejo = await PanelRepositoryImpl(remoto).obtenerPanel();
    expect(viejo.configuracion.listas.estados, isEmpty);
    expect(viejo.configuracion.esProtegida(TipoOpcion.estados, 'completada'), isTrue);
    expect(viejo.configuracion.esProtegida(TipoOpcion.prioridades, 'Completada'), isFalse);
  });
}
