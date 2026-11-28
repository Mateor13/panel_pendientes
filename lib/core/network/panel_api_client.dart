import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/repositories/ajustes_repository.dart';
import '../errors/app_exception.dart';

/// Habla con el endpoint JSON del Panel de Pendientes (Apps Script).
/// Apps Script responde al POST con una redirección; aquí se sigue con GET.
class PanelApiClient {
  PanelApiClient(this._http, this._ajustes);

  final http.Client _http;
  final AjustesRepository _ajustes;

  Future<dynamic> llamar(String accion, [Map<String, dynamic> datos = const {}]) async {
    final conexion = await _ajustes.leer();
    if (conexion == null) {
      throw const AppException('Falta configurar la URL y el token en Ajustes.');
    }
    http.Response resp;
    try {
      resp = await _http.post(
        Uri.parse(conexion.url),
        headers: {'Content-Type': 'text/plain;charset=utf-8'},
        body: jsonEncode({'token': conexion.token, 'accion': accion, 'datos': datos}),
      );
      var saltos = 0;
      while (const [301, 302, 303, 307].contains(resp.statusCode) &&
          resp.headers['location'] != null &&
          saltos++ < 5) {
        resp = await _http.get(Uri.parse(resp.headers['location']!));
      }
    } on FormatException {
      throw const AppException('La URL del panel no es válida.');
    } catch (_) {
      throw const AppException('No pude conectar. Revisa tu internet.');
    }
    if (resp.statusCode != 200) {
      throw AppException('El panel respondió con error ${resp.statusCode}.');
    }
    final Map<String, dynamic> cuerpo;
    try {
      cuerpo = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw const AppException(
          'Respuesta no válida. Revisa que la URL termine en /exec y el acceso sea "Cualquier persona".');
    }
    if (cuerpo['ok'] != true) {
      throw AppException('${cuerpo['error'] ?? 'Error desconocido.'}');
    }
    return cuerpo['resultado'];
  }
}
