import '../../core/network/panel_api_client.dart';

/// Acceso crudo a las acciones del panel. Devuelve JSON sin interpretar.
abstract class PanelRemoteDataSource {
  Future<Map<String, dynamic>> leer();
  Future<void> agregar(Map<String, dynamic> datos);
  Future<void> actualizar(Map<String, dynamic> datos);
  Future<void> comentar(Map<String, dynamic> datos);
  Future<List<String>> agregarPersona(Map<String, dynamic> datos);
  Future<List<String>> quitarPersona(String nombre);
  Future<void> guardarOpciones(Map<String, dynamic> datos);
  Future<Map<String, dynamic>> leerAjustes();
  Future<Map<String, dynamic>> guardarAjustes(Map<String, dynamic> datos);
  Future<Map<String, dynamic>> enviarResumenSemanal();
}

class PanelRemoteDataSourceImpl implements PanelRemoteDataSource {
  PanelRemoteDataSourceImpl(this._cliente);

  final PanelApiClient _cliente;

  @override
  Future<Map<String, dynamic>> leer() async => Map<String, dynamic>.from(await _cliente.llamar('leer') as Map);

  @override
  Future<void> agregar(Map<String, dynamic> datos) => _cliente.llamar('agregar', datos);

  @override
  Future<void> actualizar(Map<String, dynamic> datos) => _cliente.llamar('actualizar', datos);

  @override
  Future<void> comentar(Map<String, dynamic> datos) => _cliente.llamar('comentar', datos);

  List<String> _personal(dynamic r) => ((r as Map)['personal'] as List).map((e) => e.toString()).toList();

  @override
  Future<List<String>> agregarPersona(Map<String, dynamic> datos) async =>
      _personal(await _cliente.llamar('agregarPersona', datos));

  @override
  Future<List<String>> quitarPersona(String nombre) async =>
      _personal(await _cliente.llamar('quitarPersona', {'nombre': nombre}));

  @override
  Future<void> guardarOpciones(Map<String, dynamic> datos) => _cliente.llamar('guardarOpciones', datos);

  Map<String, dynamic> _mapa(dynamic r) => r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{};

  @override
  Future<Map<String, dynamic>> leerAjustes() async => _mapa(await _cliente.llamar('leerAjustes'));

  @override
  Future<Map<String, dynamic>> guardarAjustes(Map<String, dynamic> datos) async =>
      _mapa(await _cliente.llamar('guardarAjustes', datos));

  @override
  Future<Map<String, dynamic>> enviarResumenSemanal() async => _mapa(await _cliente.llamar('enviarResumenSemanal'));
}
