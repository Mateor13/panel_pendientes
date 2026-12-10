import 'package:flutter/foundation.dart';

import '../../domain/entities/pendiente.dart';
import '../../domain/entities/recordatorio.dart';
import '../../domain/repositories/recordatorios_repository.dart';

/// Recordatorios en el teléfono: el ajuste (guardado en el dispositivo) y los avisos programados, que se
/// rehacen cada vez que cambian los pendientes, la persona o el ajuste.
class RecordatoriosNotifier extends ChangeNotifier {
  RecordatoriosNotifier(this._notificador, this._prefs, {DateTime Function()? reloj})
      : _reloj = reloj ?? DateTime.now;

  final Notificador _notificador;
  final PreferenciasRecordatorio _prefs;
  final DateTime Function() _reloj;

  AjusteRecordatorio _ajuste = const AjusteRecordatorio();
  bool _cargado = false;
  List<Pendiente>? _pendientes;
  String? _yo;
  String? _firma;
  int _programados = 0;
  Future<void> _cola = Future.value();

  AjusteRecordatorio get ajuste => _ajuste;
  bool get disponible => _notificador.disponible;

  /// Cuántos avisos quedaron programados la última vez.
  int get programados => _programados;

  Future<void> cargar() async {
    _ajuste = await _prefs.leerRecordatorio();
    _cargado = true;
    notifyListeners();
    _reprogramar();
  }

  /// Guarda el ajuste. Al activarlo pide permiso; si se niega, queda apagado y devuelve el motivo.
  Future<String?> cambiar(AjusteRecordatorio nuevo) async {
    if (nuevo.activo && !_ajuste.activo && !await _notificador.pedirPermiso()) {
      return 'Sin permiso para notificaciones. Actívalo en los ajustes de Android para Pendientes.';
    }
    _ajuste = nuevo;
    notifyListeners();
    await _prefs.guardarRecordatorio(nuevo);
    _reprogramar();
    return null;
  }

  /// Pide permiso para notificar (al poner un recordatorio a un pendiente). true si se puede avisar.
  Future<bool> pedirPermiso() async => _notificador.disponible && await _notificador.pedirPermiso();

  /// Lo llama la pantalla principal con los pendientes actuales y quién usa la app.
  void sincronizar(List<Pendiente>? pendientes, String? yo) {
    if (identical(pendientes, _pendientes) && yo == _yo) return;
    _pendientes = pendientes;
    _yo = yo;
    _reprogramar();
  }

  void _reprogramar() {
    if (!_cargado || !_notificador.disponible) return;
    final pendientes = _pendientes, yo = _yo;
    // Sin datos todavía no se toca lo que ya estaba programado.
    if (pendientes == null || yo == null) return;
    // Los avisos propios de cada pendiente suenan siempre; el ajuste general solo si está activado.
    final lista = calcularRecordatorios(pendientes, yo, _ajuste.activo ? _ajuste.antelacion : null, _reloj());
    final firma = lista.map((r) => '${r.cuando.millisecondsSinceEpoch}|${r.titulo}|${r.cuerpo}').join('\n');
    if (firma == _firma) return;
    _firma = firma;
    // En cola: dos cambios seguidos no se pisan a mitad de programar.
    _cola = _cola.then((_) => _notificador.programar(lista)).then((_) {
      _programados = lista.length;
      notifyListeners();
    }).catchError((Object _) {
      _firma = null; // se reintenta en el próximo cambio
    });
  }
}
