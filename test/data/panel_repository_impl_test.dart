import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/data/datasources/panel_remote_datasource.dart';
import 'package:panel_pendientes/data/repositories/panel_repository_impl.dart';
import 'package:panel_pendientes/domain/entities/cambios_pendiente.dart';
import 'package:panel_pendientes/domain/entities/checklist_item.dart';
import 'package:panel_pendientes/domain/entities/nuevo_pendiente.dart';
import 'package:panel_pendientes/domain/entities/persona.dart';

class _RemotoFalso implements PanelRemoteDataSource {
  Map<String, dynamic>? ultimoAgregar;
  Map<String, dynamic>? ultimoActualizar;

  @override
  Future<Map<String, dynamic>> leer() async => {'tareas': [], 'config': {}};
  @override
  Future<void> agregar(Map<String, dynamic> datos) async => ultimoAgregar = datos;
  @override
  Future<void> actualizar(Map<String, dynamic> datos) async => ultimoActualizar = datos;
  @override
  Future<void> comentar(Map<String, dynamic> datos) async {}
}

void main() {
  test('elige la hoja según los responsables', () {
    expect(PanelRepositoryImpl.hojaPara([Persona.mateo, Persona.joss]), 'EQUIPO DINAMITA');
    expect(PanelRepositoryImpl.hojaPara([Persona.joss]), 'JOSS');
    expect(PanelRepositoryImpl.hojaPara([Persona.mateo]), 'MATEO');
  });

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
    expect(remoto.ultimoAgregar!['hoja'], 'MATEO');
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
}
