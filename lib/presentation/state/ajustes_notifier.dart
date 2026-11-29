import 'package:flutter/foundation.dart';

import '../../domain/entities/persona.dart';
import '../../domain/repositories/ajustes_repository.dart';

/// Si la app tiene conexión configurada (.env) y quién la está usando.
class AjustesNotifier extends ChangeNotifier {
  AjustesNotifier(this._repo);

  final AjustesRepository _repo;

  Persona? _yo;
  bool _listo = false;

  /// La app se compiló con PANEL_URL y PANEL_TOKEN.
  bool get configurado => _repo.leerConexion() != null;

  /// Para mostrar a qué servidor se conecta, sin el token.
  String get servidor => Uri.tryParse(_repo.leerConexion()?.url ?? '')?.host ?? '';

  Persona? get yo => _yo;
  bool get listo => _listo;

  Future<void> cargar() async {
    _yo = await _repo.leerYo();
    _listo = true;
    notifyListeners();
  }

  Future<void> elegir(Persona yo) async {
    await _repo.guardarYo(yo);
    _yo = yo;
    notifyListeners();
  }

  /// Vuelve a la pantalla de inicio para elegir otra persona.
  Future<void> cambiarPersona() async {
    await _repo.olvidarYo();
    _yo = null;
    notifyListeners();
  }
}
