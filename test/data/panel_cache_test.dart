import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/core/errors/app_exception.dart';
import 'package:panel_pendientes/data/datasources/panel_remote_datasource.dart';
import 'package:panel_pendientes/data/repositories/panel_repository_impl.dart';
import 'package:panel_pendientes/domain/repositories/panel_cache.dart';

class _Remoto implements PanelRemoteDataSource {
  _Remoto(this.respuesta);
  Map<String, dynamic>? respuesta;

  @override
  Future<Map<String, dynamic>> leer() async {
    final r = respuesta;
    if (r == null) throw const AppException('Sin conexión');
    return r;
  }

  @override
  Future<Map<String, dynamic>> agregar(Map<String, dynamic> datos) async => const {};
  @override
  Future<Map<String, dynamic>> actualizar(Map<String, dynamic> datos) async => const {};
  @override
  Future<Map<String, dynamic>> actualizarVarios(Map<String, dynamic> datos) async => const {};
  @override
  Future<Map<String, dynamic>> comentar(Map<String, dynamic> datos) async => const {};
  @override
  Future<List<String>> agregarPersona(Map<String, dynamic> datos) async => const [];
  @override
  Future<List<String>> quitarPersona(String nombre) async => const [];
  @override
  Future<Map<String, dynamic>> guardarListas(Map<String, dynamic> datos) async => const {};
  @override
  Future<Map<String, dynamic>> leerAjustes() async => const {};
  @override
  Future<Map<String, dynamic>> guardarAjustes(Map<String, dynamic> datos) async => const {};
  @override
  Future<Map<String, dynamic>> enviarResumenSemanal() async => const {};
}

class _Cache implements PanelCache {
  String? guardado;
  bool fallaAlGuardar = false;

  @override
  Future<void> guardarPanel(String json) async {
    if (fallaAlGuardar) throw StateError('disco lleno');
    guardado = json;
  }

  @override
  Future<String?> leerPanel() async => guardado;
}

void main() {
  final json = {
    'tareas': [
      {
        'tarea': 'Uno',
        'estado': 'En curso',
        'responsables': ['Mateo'],
        'hoja': 'MATEO',
        'ultimoCambio': '2026-11-05',
        'bloqueo': {'m': 'x', 'q': 'Joss', 'd': 'Dos'}
      },
    ],
    'config': {},
  };

  test('con conexión: devuelve el panel y guarda una copia', () async {
    final cache = _Cache();
    final panel = await PanelRepositoryImpl(_Remoto(json), cache).obtenerPanel();
    expect(panel.desdeCache, isFalse);
    expect(panel.pendientes.single.ultimoCambio, DateTime(2026, 11, 5));
    expect(panel.pendientes.single.bloqueo!.dependeDe, 'Dos');
    expect(jsonDecode(cache.guardado!)['tareas'], hasLength(1));
  });

  test('sin conexión y con copia: devuelve la copia marcada', () async {
    final cache = _Cache()..guardado = jsonEncode(json);
    final panel = await PanelRepositoryImpl(_Remoto(null), cache).obtenerPanel();
    expect(panel.desdeCache, isTrue);
    expect(panel.pendientes.single.tarea, 'Uno');
  });

  test('sin conexión y sin copia: el error sigue saliendo', () async {
    expect(PanelRepositoryImpl(_Remoto(null), _Cache()).obtenerPanel(), throwsA(isA<AppException>()));
  });

  test('una copia dañada no tapa el error de conexión', () async {
    final cache = _Cache()..guardado = '{no es json';
    expect(PanelRepositoryImpl(_Remoto(null), cache).obtenerPanel(), throwsA(isA<AppException>()));
  });

  test('si no se puede guardar la copia, igual se ve el panel', () async {
    final cache = _Cache()..fallaAlGuardar = true;
    final panel = await PanelRepositoryImpl(_Remoto(json), cache).obtenerPanel();
    expect(panel.pendientes, hasLength(1));
  });
}
