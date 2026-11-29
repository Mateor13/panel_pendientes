import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/entities/conexion.dart';
import '../../domain/entities/persona.dart';
import '../../domain/repositories/ajustes_repository.dart';

/// De dónde sale la conexión con el panel, según cómo se compiló la app:
/// - Con `PANEL_PROXY` (web en Vercel y APK): se habla con el intermediario, que guarda el token;
///   la app solo lleva la dirección del intermediario y pide la clave de equipo una vez.
/// - Con `PANEL_URL` y `PANEL_TOKEN` (desarrollo local con `--dart-define-from-file=.env`): directo al panel.
/// En el dispositivo se recuerdan la clave de equipo y quién está usando la app.
class AjustesRepositoryImpl implements AjustesRepository {
  AjustesRepositoryImpl([FlutterSecureStorage? almacen]) : _almacen = almacen ?? const FlutterSecureStorage();

  final FlutterSecureStorage _almacen;

  static const _proxy = String.fromEnvironment('PANEL_PROXY');
  static const _url = String.fromEnvironment('PANEL_URL');
  static const _token = String.fromEnvironment('PANEL_TOKEN');

  static const _kYo = 'panel_yo';
  static const _kClave = 'panel_clave_equipo';

  String? _clave;

  @override
  bool get usaIntermediario => _proxy.trim().isNotEmpty;

  /// En la web, "/api/panel" se resuelve contra la página actual.
  String get _urlIntermediario {
    final p = _proxy.trim();
    return p.startsWith('http') ? p : Uri.base.resolve(p).toString();
  }

  @override
  Conexion? leerConexion() {
    if (usaIntermediario) {
      final c = _clave;
      return c == null || c.isEmpty ? null : Conexion(url: _urlIntermediario, token: c);
    }
    return _url.trim().isEmpty || _token.trim().isEmpty ? null : Conexion(url: _url.trim(), token: _token.trim());
  }

  @override
  Future<String?> leerClave() async {
    if (!usaIntermediario) return null;
    _clave = await _almacen.read(key: _kClave);
    return _clave;
  }

  @override
  Future<void> guardarClave(String clave) async {
    _clave = clave.trim();
    await _almacen.write(key: _kClave, value: _clave);
  }

  @override
  Future<void> olvidarClave() async {
    _clave = null;
    await _almacen.delete(key: _kClave);
  }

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
