import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/entities/conexion.dart';
import '../../domain/entities/persona.dart';
import '../../domain/repositories/ajustes_repository.dart';

/// Guarda la URL, el token y quién eres en el almacén seguro del dispositivo.
class AjustesRepositoryImpl implements AjustesRepository {
  AjustesRepositoryImpl([FlutterSecureStorage? almacen]) : _almacen = almacen ?? const FlutterSecureStorage();

  final FlutterSecureStorage _almacen;

  static const _kUrl = 'panel_url';
  static const _kToken = 'panel_token';
  static const _kYo = 'panel_yo';

  @override
  Future<Conexion?> leer() async {
    final url = await _almacen.read(key: _kUrl);
    final token = await _almacen.read(key: _kToken);
    final yo = await _almacen.read(key: _kYo);
    if (url == null || token == null || url.isEmpty || token.isEmpty) return null;
    return Conexion(
      url: url,
      token: token,
      yo: Persona.values.firstWhere((p) => p.name == yo, orElse: () => Persona.mateo),
    );
  }

  @override
  Future<void> guardar(Conexion conexion) async {
    await _almacen.write(key: _kUrl, value: conexion.url.trim());
    await _almacen.write(key: _kToken, value: conexion.token.trim());
    await _almacen.write(key: _kYo, value: conexion.yo.name);
  }
}
