import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../../core/errors/app_exception.dart';
import '../../domain/entities/actualizacion.dart';
import '../../domain/repositories/actualizaciones_repository.dart';

/// Busca `apk/ultima.json` en el sitio de Vercel, descarga la APK de la arquitectura del teléfono
/// y abre el instalador (MainActivity.kt, canal "panel_pendientes/actualizar").
class ActualizacionesRepositoryImpl implements ActualizacionesRepository {
  ActualizacionesRepositoryImpl(this._http, {Uri? sitio, MethodChannel? canal})
      : _sitio = sitio ?? _sitioCompilado(),
        _canal = canal ?? const MethodChannel('panel_pendientes/actualizar');

  final http.Client _http;
  final Uri? _sitio;
  final MethodChannel _canal;

  /// La APK se compila con PANEL_PROXY = https://<sitio>/api/panel: el sitio es su origen.
  static Uri? _sitioCompilado() {
    const proxy = String.fromEnvironment('PANEL_PROXY');
    final u = Uri.tryParse(proxy.trim());
    return u != null && u.hasScheme && u.host.isNotEmpty ? Uri.parse(u.origin) : null;
  }

  @override
  bool get disponible => !kIsWeb && Platform.isAndroid && _sitio != null;

  /// En la web, el propio sitio (la APK está en /apk/); en la APK, el sitio con el que se compiló.
  Uri? get _base => kIsWeb ? Uri.base : _sitio;

  Future<Map<String, dynamic>?> _manifiesto() async {
    final base = _base;
    if (base == null) return null;
    final resp = await _http
        .get(base.resolve('/apk/ultima.json?t=${DateTime.now().millisecondsSinceEpoch}'))
        .timeout(const Duration(seconds: 15));
    if (resp.statusCode == 404) return null; // aún no se publicó ninguna
    if (resp.statusCode != 200) throw AppException('No pude leer la versión publicada (${resp.statusCode}).');
    final m = jsonDecode(utf8.decode(resp.bodyBytes));
    return m is Map ? Map<String, dynamic>.from(m) : null;
  }

  @override
  Uri? direccionDe(String archivo) => _base?.resolve('/${archivo.replaceFirst(RegExp('^/'), '')}');

  @override
  Future<ApkPublicada?> apkPublicada() async {
    final m = await _manifiesto();
    return m == null ? null : ApkPublicada.de(m);
  }

  Future<Map<String, dynamic>> _info() async =>
      Map<String, dynamic>.from(await _canal.invokeMethod<Map<Object?, Object?>>('info') ?? const {});

  @override
  Future<String?> versionInstalada() async {
    if (kIsWeb || !Platform.isAndroid) return null;
    final info = await _info();
    return '${info['version']} (${Actualizacion.buildInstalado((info['codigo'] as num?)?.toInt() ?? 0)})';
  }

  @override
  Future<Actualizacion?> buscar() async {
    if (!disponible) return null;
    final manifiesto = await _manifiesto();
    if (manifiesto == null) return null;
    final info = await _info();
    return Actualizacion.elegir(
      manifiesto,
      versionCode: (info['codigo'] as num?)?.toInt() ?? 0,
      abis: [for (final a in (info['abis'] as List?) ?? const []) '$a'],
    );
  }

  @override
  Future<bool> puedeInstalar() async => await _canal.invokeMethod<bool>('puedeInstalar') ?? false;

  @override
  Future<void> pedirPermiso() => _canal.invokeMethod<void>('pedirPermiso');

  @override
  Future<void> descargarEInstalar(Actualizacion a, void Function(double avance) alAvanzar) async {
    final carpeta = Directory('${(await _info())['carpeta']}');
    // Se borran descargas anteriores: solo se guarda la que se va a instalar.
    if (carpeta.existsSync()) {
      for (final f in carpeta.listSync()) {
        f.deleteSync(recursive: true);
      }
    } else {
      carpeta.createSync(recursive: true);
    }
    final destino = File('${carpeta.path}/Pendientes-${a.version}-${a.build}.apk');
    final resp = await _http.send(http.Request('GET', _sitio!.resolve(a.archivo)));
    if (resp.statusCode != 200) throw AppException('No pude descargar la actualización (${resp.statusCode}).');
    final total = resp.contentLength ?? a.tamano;
    var recibido = 0;
    final salida = destino.openWrite();
    try {
      await for (final trozo in resp.stream) {
        salida.add(trozo);
        recibido += trozo.length;
        if (total > 0) alAvanzar((recibido / total).clamp(0, 1).toDouble());
      }
    } on Object {
      throw const AppException('Se cortó la descarga. Revisa tu internet e intenta de nuevo.');
    } finally {
      await salida.close();
    }
    if (a.tamano > 0 && recibido != a.tamano) {
      destino.deleteSync();
      throw const AppException('La descarga quedó incompleta. Intenta de nuevo.');
    }
    // Android comprueba la firma: solo instala la APK si está firmada con la misma llave que la instalada.
    await _canal.invokeMethod<void>('instalar', {'ruta': destino.path});
  }
}
