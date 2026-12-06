import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../domain/entities/recordatorio.dart';
import '../../domain/repositories/recordatorios_repository.dart';

/// Recordatorios con flutter_local_notifications (solo Android). Cada aviso es un momento exacto, así que
/// se programa en UTC: no hace falta saber la zona horaria del teléfono.
class NotificadorImpl implements Notificador {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _inicio;

  static const _detalles = NotificationDetails(
    android: AndroidNotificationDetails(
      'recordatorios',
      'Recordatorios',
      channelDescription: 'Aviso antes de cada pendiente con fecha',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  @override
  bool get disponible => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _iniciar() => _inicio ??= _plugin
      .initialize(settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')))
      .then((_) {});

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<bool> pedirPermiso() async {
    if (!disponible) return false;
    await _iniciar();
    final android = _android;
    if (android == null) return false;
    if (await android.areNotificationsEnabled() ?? false) return true;
    return await android.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> programar(List<Recordatorio> recordatorios) async {
    if (!disponible) return;
    await _iniciar();
    await _plugin.cancelAllPendingNotifications();
    for (final r in recordatorios) {
      final cuando = tz.TZDateTime.from(r.cuando, tz.UTC);
      try {
        await _agendar(r, cuando, AndroidScheduleMode.exactAllowWhileIdle);
      } on PlatformException {
        // Sin permiso de alarmas exactas: el aviso puede llegar unos minutos tarde.
        await _agendar(r, cuando, AndroidScheduleMode.inexactAllowWhileIdle);
      }
    }
  }

  Future<void> _agendar(Recordatorio r, tz.TZDateTime cuando, AndroidScheduleMode modo) => _plugin.zonedSchedule(
        id: r.id,
        title: r.titulo,
        body: r.cuerpo,
        scheduledDate: cuando,
        notificationDetails: _detalles,
        androidScheduleMode: modo,
      );
}
