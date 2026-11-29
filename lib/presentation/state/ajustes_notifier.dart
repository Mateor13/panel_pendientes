import 'package:flutter/foundation.dart';

import '../../domain/entities/persona.dart';
import '../../domain/repositories/ajustes_repository.dart';

/// Si la app tiene conexión configurada, la clave de equipo (con intermediario) y quién la está usando.
class AjustesNotifier extends ChangeNotifier {
  AjustesNotifier(this._repo);

  final AjustesRepository _repo;

  Persona? _yo;
  bool _listo = false;

  /// La app se compiló con el intermediario o con PANEL_URL y PANEL_TOKEN.
  bool get configurado => _repo.usaIntermediario || _repo.leerConexion() != null;

  bool get usaIntermediario => _repo.usaIntermediario;

  /// Con intermediario y sin clave de equipo guardada: hay que pedirla.
  bool get necesitaClave => _repo.usaIntermediario && _repo.leerConexion() == null;

  /// Para mostrar a qué servidor se conecta, sin el token.
  String get servidor => Uri.tryParse(_repo.leerConexion()?.url ?? '')?.host ?? '';

  Persona? get yo => _yo;
  bool get listo => _listo;

  Future<void> cargar() async {
    await _repo.leerClave();
    _yo = await _repo.leerYo();
    _listo = true;
    notifyListeners();
  }

  Future<void> guardarClave(String clave) async {
    await _repo.guardarClave(clave);
    notifyListeners();
  }

  /// Vuelve a pedir la clave de equipo (si cambió o se escribió mal).
  Future<void> olvidarClave() async {
    await _repo.olvidarClave();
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
