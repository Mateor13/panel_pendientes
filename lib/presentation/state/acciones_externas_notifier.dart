import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/accion_externa.dart';
import '../../domain/repositories/fuente_enlaces.dart';
import '../../domain/usecases/interpretar_enlace.dart';

/// Guarda la última petición externa hasta que la pantalla principal pueda atenderla
/// (por ejemplo, cuando el panel ya cargó).
class AccionesExternasNotifier extends ChangeNotifier {
  AccionesExternasNotifier(this._fuente);

  final FuenteEnlaces _fuente;
  StreamSubscription<Uri>? _suscripcion;
  AccionExterna? _pendiente;

  AccionExterna? get pendiente => _pendiente;

  Future<void> iniciar() async {
    try {
      final primero = await _fuente.inicial();
      if (primero != null) _recibir(primero);
    } on Object {
      // Sin soporte de enlaces en esta plataforma: la app funciona igual.
    }
    _suscripcion = _fuente.nuevos.listen(_recibir, onError: (Object _) {});
  }

  void _recibir(Uri enlace) {
    final accion = interpretarEnlace(enlace);
    if (accion == null) return;
    _pendiente = accion;
    notifyListeners();
  }

  /// La pantalla ya la atendió.
  void consumir() {
    if (_pendiente == null) return;
    _pendiente = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _suscripcion?.cancel();
    super.dispose();
  }
}
