import 'package:flutter_test/flutter_test.dart';

import '../../tool/configurar_android.dart';

const _manifiestoDeFlutter = '''<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application
        android:label="panel_pendientes"
        android:name="\${applicationName}"
        android:icon="@mipmap/ic_launcher">
        <activity
            android:name=".MainActivity"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>
    </application>
    <queries>
        <intent>
            <action android:name="android.intent.action.PROCESS_TEXT"/>
            <data android:mimeType="text/plain"/>
        </intent>
    </queries>
</manifest>
''';

void main() {
  group('leerApplicationId', () {
    test('Groovy y Kotlin DSL', () {
      expect(leerApplicationId('defaultConfig {\n applicationId "com.novo.pendientes"\n}'), 'com.novo.pendientes');
      expect(leerApplicationId('defaultConfig {\n applicationId = "com.novo.pendientes"\n}'), 'com.novo.pendientes');
      expect(leerApplicationId("applicationId 'com.x.y'"), 'com.x.y');
    });
    test('sin applicationId', () {
      expect(leerApplicationId('namespace = "com.x"'), isNull);
    });
  });

  group('parcharManifiesto', () {
    final parchado = parcharManifiesto(_manifiestoDeFlutter);

    test('agrega el enlace panelpendientes:// y la referencia a los atajos dentro de la actividad', () {
      expect(parchado, contains('android:scheme="panelpendientes"'));
      expect(parchado, contains('android:resource="@xml/shortcuts"'));
      expect(parchado.indexOf('panelpendientes'), lessThan(parchado.indexOf('</activity>')));
    });

    test('añade https al bloque <queries> que ya existía, sin crear otro', () {
      expect(parchado, contains('android:scheme="https"'));
      expect('<queries>'.allMatches(parchado).length, 1);
      expect(parchado, contains('PROCESS_TEXT'));
    });

    test('pone el nombre visible "Pendientes"', () {
      expect(parchado, contains('android:label="Pendientes"'));
      expect(parchado, isNot(contains('android:label="panel_pendientes"')));
    });

    test('es idempotente', () {
      expect(parcharManifiesto(parchado), parchado);
    });

    test('pide internet y micrófono, y consulta el reconocimiento de voz (una sola vez)', () {
      expect(parchado, contains('android:name="android.permission.INTERNET"'));
      expect(parchado, contains('android:name="android.permission.RECORD_AUDIO"'));
      expect('android.speech.RecognitionService'.allMatches(parchado).length, 1);
      expect(parchado.indexOf('RECORD_AUDIO'), lessThan(parchado.indexOf('<application')));
    });

    test('puede abrir el instalador con la APK descargada (permiso y FileProvider, una sola vez)', () {
      expect(parchado, contains('android:name="android.permission.REQUEST_INSTALL_PACKAGES"'));
      expect(r'android:authorities="${applicationId}.actualizaciones"'.allMatches(parchado).length, 1);
      expect(parchado, contains('android:resource="@xml/rutas_actualizacion"'));
      expect(parchado.indexOf('<provider'), lessThan(parchado.indexOf('</application>')));
      expect(rutasActualizacionXml, contains('path="actualizaciones/"'));
    });

    test('recordatorios: permisos de notificaciones y alarmas, y los receptores del plugin (una sola vez)', () {
      expect(parchado, contains('android:name="android.permission.POST_NOTIFICATIONS"'));
      expect(parchado, contains('android:name="android.permission.RECEIVE_BOOT_COMPLETED"'));
      expect(parchado, contains('android:name="android.permission.USE_EXACT_ALARM"'));
      expect(parchado, contains('SCHEDULE_EXACT_ALARM" android:maxSdkVersion="32"'));
      expect('ScheduledNotificationReceiver"'.allMatches(parchado).length, 1);
      expect('ScheduledNotificationBootReceiver"'.allMatches(parchado).length, 1);
      expect(parchado.indexOf('ScheduledNotificationReceiver'), lessThan(parchado.indexOf('</application>')));
    });

    test('sin <queries> lo crea', () {
      final sin = _manifiestoDeFlutter.replaceAll(RegExp(r'<queries>[\s\S]*</queries>\n'), '');
      final p = parcharManifiesto(sin);
      expect('<queries>'.allMatches(p).length, 1);
      expect(parcharManifiesto(p), p);
    });

    test('un manifiesto sin actividad da un error claro', () {
      expect(() => parcharManifiesto('<manifest><application/></manifest>'), throwsFormatException);
    });
  });

  test('atajosXml usa el applicationId y las dos capacidades del Asistente', () {
    final xml = atajosXml('com.novo.pendientes');
    expect(xml, contains('android:targetPackage="com.novo.pendientes"'));
    expect(xml, contains('android:targetClass="com.novo.pendientes.MainActivity"'));
    expect(xml, contains('actions.intent.CREATE_THING'));
    expect(xml, contains('actions.intent.OPEN_APP_FEATURE'));
    expect(xml, contains('panelpendientes://nuevo{?tarea}'));
  });
}
