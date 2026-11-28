import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/plantilla.dart';
import '../../domain/repositories/apariencia_repository.dart';
import '../../domain/repositories/panel_cache.dart';
import '../../domain/repositories/plantillas_repository.dart';

/// Datos sin secretos que se guardan en el dispositivo: plantillas, modo compacto y la copia del panel.
/// (El token y la URL siguen en el almacén seguro.)
class PreferenciasLocales implements PlantillasRepository, AparienciaRepository, PanelCache {
  static const _kPlantillas = 'plantillas_v1';
  static const _kCompacto = 'compacto_v1';
  static const _kPanel = 'panel_cache_v1';

  @override
  Future<List<Plantilla>> leer() async {
    final p = await SharedPreferences.getInstance();
    final crudo = p.getString(_kPlantillas);
    if (crudo == null) return const [];
    try {
      final lista = jsonDecode(crudo);
      if (lista is! List) return const [];
      return lista.map(Plantilla.desdeJson).whereType<Plantilla>().take(Plantilla.maximo).toList();
    } on FormatException {
      return const [];
    }
  }

  @override
  Future<void> guardar(List<Plantilla> plantillas) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kPlantillas, jsonEncode(plantillas.map((e) => e.toJson()).toList()));
  }

  @override
  Future<bool> leerCompacto() async => (await SharedPreferences.getInstance()).getBool(_kCompacto) ?? false;

  @override
  Future<void> guardarCompacto(bool compacto) async =>
      (await SharedPreferences.getInstance()).setBool(_kCompacto, compacto);

  // La copia del panel usa los mismos métodos genéricos de PanelCache.
  @override
  Future<void> guardarPanel(String json) async => (await SharedPreferences.getInstance()).setString(_kPanel, json);

  @override
  Future<String?> leerPanel() async => (await SharedPreferences.getInstance()).getString(_kPanel);
}
