import '../../core/network/panel_api_client.dart';

/// Acceso crudo a las acciones del panel. Devuelve JSON sin interpretar.
abstract class PanelRemoteDataSource {
  Future<Map<String, dynamic>> leer();
  Future<void> agregar(Map<String, dynamic> datos);
  Future<void> actualizar(Map<String, dynamic> datos);
  Future<void> comentar(Map<String, dynamic> datos);
}

class PanelRemoteDataSourceImpl implements PanelRemoteDataSource {
  PanelRemoteDataSourceImpl(this._cliente);

  final PanelApiClient _cliente;

  @override
  Future<Map<String, dynamic>> leer() async =>
      Map<String, dynamic>.from(await _cliente.llamar('leer') as Map);

  @override
  Future<void> agregar(Map<String, dynamic> datos) => _cliente.llamar('agregar', datos);

  @override
  Future<void> actualizar(Map<String, dynamic> datos) => _cliente.llamar('actualizar', datos);

  @override
  Future<void> comentar(Map<String, dynamic> datos) => _cliente.llamar('comentar', datos);
}
