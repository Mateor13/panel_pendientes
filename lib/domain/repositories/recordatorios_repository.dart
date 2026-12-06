import '../entities/recordatorio.dart';

/// Dónde se guarda en el dispositivo si se avisa y con cuánta antelación.
abstract interface class PreferenciasRecordatorio {
  Future<AjusteRecordatorio> leerRecordatorio();
  Future<void> guardarRecordatorio(AjusteRecordatorio ajuste);
}

/// Notificaciones del sistema programadas en el teléfono.
abstract interface class Notificador {
  /// Solo en la app de Android (la web no puede avisar con la pestaña cerrada).
  bool get disponible;

  /// Pide permiso para mostrar notificaciones. true si quedó concedido.
  Future<bool> pedirPermiso();

  /// Reemplaza los avisos programados por [recordatorios] (lista vacía: los quita todos).
  Future<void> programar(List<Recordatorio> recordatorios);
}
