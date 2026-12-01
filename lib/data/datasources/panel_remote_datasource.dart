import '../../core/network/panel_api_client.dart';

/// Acceso crudo a las acciones del panel. Devuelve JSON sin interpretar.
abstract class PanelRemoteDataSource {
  Future<Map<String, dynamic>> leer();

  /// Las escrituras devuelven lo que responde el panel (desde esta versión, con el pendiente como quedó).
  Future<Map<String, dynamic>> agregar(Map<String, dynamic> datos);
  Future<Map<String, dynamic>> actualizar(Map<String, dynamic> datos);
  Future<Map<String, dynamic>> actualizarVarios(Map<String, dynamic> datos);
  Future<Map<String, dynamic>> comentar(Map<String, dynamic> datos);
  Future<List<String>> agregarPersona(Map<String, dynamic> datos);
  Future<List<String>> quitarPersona(String nombre);
  Future<Map<String, dynamic>> guardarListas(Map<String, dynamic> datos);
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
  Future<Map<String, dynamic>> agregar(Map<String, dynamic> datos) async =>
      _mapa(await _cliente.llamar('agregar', datos));

  @override
  Future<Map<String, dynamic>> actualizar(Map<String, dynamic> datos) async =>
      _mapa(await _cliente.llamar('actualizar', datos));

  @override
  Future<Map<String, dynamic>> actualizarVarios(Map<String, dynamic> datos) async =>
      _mapa(await _cliente.llamar('actualizarVarios', datos));

  @override
  Future<Map<String, dynamic>> comentar(Map<String, dynamic> datos) async =>
      _mapa(await _cliente.llamar('comentar', datos));

  List<String> _personal(dynamic r) => ((r as Map)['personal'] as List).map((e) => e.toString()).toList();

  @override
  Future<List<String>> agregarPersona(Map<String, dynamic> datos) async =>
      _personal(await _cliente.llamar('agregarPersona', datos));

  @override
  Future<List<String>> quitarPersona(String nombre) async =>
      _personal(await _cliente.llamar('quitarPersona', {'nombre': nombre}));

  @override
  Future<Map<String, dynamic>> guardarListas(Map<String, dynamic> datos) async =>
      _mapa(await _cliente.llamar('guardarListas', datos));

  Map<String, dynamic> _mapa(dynamic r) => r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{};

  @override
  Future<Map<String, dynamic>> leerAjustes() async => _mapa(await _cliente.llamar('leerAjustes'));

  @override
  Future<Map<String, dynamic>> guardarAjustes(Map<String, dynamic> datos) async =>
      _mapa(await _cliente.llamar('guardarAjustes', datos));

  @override
  Future<Map<String, dynamic>> enviarResumenSemanal() async => _mapa(await _cliente.llamar('enviarResumenSemanal'));
}
