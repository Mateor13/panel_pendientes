import 'package:flutter/foundation.dart';

import '../../domain/entities/conexion.dart';
import '../../domain/repositories/ajustes_repository.dart';

class AjustesNotifier extends ChangeNotifier {
  AjustesNotifier(this._repo);

  final AjustesRepository _repo;

  Conexion? _conexion;
  bool _listo = false;

  Conexion? get conexion => _conexion;
  bool get listo => _listo;

  Future<void> cargar() async {
    _conexion = await _repo.leer();
    _listo = true;
    notifyListeners();
  }

  Future<void> guardar(Conexion c) async {
    await _repo.guardar(c);
    _conexion = c;
    notifyListeners();
  }
}
