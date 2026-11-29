import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/entities/conexion.dart';
import '../../domain/entities/persona.dart';
import '../../domain/repositories/ajustes_repository.dart';

/// La URL y el token llegan al compilar desde el archivo `.env`
/// (`flutter run --dart-define-from-file=.env`); no se escriben ni se guardan en la app.
/// En el dispositivo solo se recuerda quién la está usando.
class AjustesRepositoryImpl implements AjustesRepository {
  AjustesRepositoryImpl([FlutterSecureStorage? almacen]) : _almacen = almacen ?? const FlutterSecureStorage();

  final FlutterSecureStorage _almacen;

  static const _url = String.fromEnvironment('PANEL_URL');
  static const _token = String.fromEnvironment('PANEL_TOKEN');

  static const _kYo = 'panel_yo';

  @override
  Conexion? leerConexion() =>
      _url.trim().isEmpty || _token.trim().isEmpty ? null : Conexion(url: _url.trim(), token: _token.trim());

  @override
  Future<Persona?> leerYo() async {
    final yo = await _almacen.read(key: _kYo);
    return yo == null || yo.isEmpty ? null : Persona(yo);
  }

  @override
  Future<void> guardarYo(Persona yo) => _almacen.write(key: _kYo, value: yo.nombre);

  @override
  Future<void> olvidarYo() => _almacen.delete(key: _kYo);
}
