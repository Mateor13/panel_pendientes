// Prepara el proyecto Android para el Asistente de Google y los atajos:
//   flutter create .            (una sola vez, si aún no existe la carpeta android)
//   dart run tool/configurar_android.dart
// Es seguro ejecutarlo varias veces: no duplica nada.
import 'dart:io';

const _esquema = 'panelpendientes';

const _filtroYAtajos = '''
            <intent-filter>
                <action android:name="android.intent.action.VIEW"/>
                <category android:name="android.intent.category.DEFAULT"/>
                <category android:name="android.intent.category.BROWSABLE"/>
                <data android:scheme="$_esquema"/>
            </intent-filter>
            <meta-data android:name="android.app.shortcuts" android:resource="@xml/shortcuts"/>
''';

const _consultaHttps = '''        <intent>
            <action android:name="android.intent.action.VIEW"/>
            <data android:scheme="https"/>
        </intent>
''';

const _consultaVoz = '''        <intent>
            <action android:name="android.speech.RecognitionService"/>
        </intent>
''';

/// Internet para hablar con el panel (Flutter solo lo pone en debug), micrófono para agendar por voz,
/// instalar paquetes para abrir el instalador con la versión nueva de la app, y para los recordatorios:
/// notificaciones, alarmas exactas y volver a programarlas al reiniciar el teléfono.
const _permisos = [
  'android.permission.INTERNET',
  'android.permission.RECORD_AUDIO',
  'android.permission.REQUEST_INSTALL_PACKAGES',
  'android.permission.POST_NOTIFICATIONS',
  'android.permission.RECEIVE_BOOT_COMPLETED',
  'android.permission.USE_EXACT_ALARM',
];

/// Alarmas exactas en Android 12 (desde el 13 basta USE_EXACT_ALARM).
const _permisoAlarmaExacta =
    '<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" android:maxSdkVersion="32"/>';

/// Receptores de flutter_local_notifications: muestran el aviso a su hora y lo reprograman tras reiniciar.
const _receptoresRecordatorios = '''        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
''';

/// Comparte con el instalador de Android la APK que la app descarga en su caché (actualizaciones).
const _proveedorActualizaciones = '''        <provider
            android:name="androidx.core.content.FileProvider"
            android:authorities="\${applicationId}.actualizaciones"
            android:exported="false"
            android:grantUriPermissions="true">
            <meta-data
                android:name="android.support.FILE_PROVIDER_PATHS"
                android:resource="@xml/rutas_actualizacion"/>
        </provider>
''';

const rutasActualizacionXml = '''<?xml version="1.0" encoding="utf-8"?>
<paths>
    <cache-path name="actualizaciones" path="actualizaciones/"/>
</paths>
''';

/// Lee el applicationId de build.gradle o build.gradle.kts.
String? leerApplicationId(String gradle) {
  final m = RegExp(r'''applicationId\s*=?\s*["\']([^"\']+)["\']''').firstMatch(gradle);
  return m?.group(1);
}

/// Agrega al manifiesto el enlace `panelpendientes://`, la referencia a los atajos, las consultas de
/// `url_launcher` y del reconocimiento de voz, los permisos, el proveedor de archivos para instalar
/// actualizaciones, los receptores de los recordatorios y el nombre visible "Pendientes". No repite lo que ya está.
String parcharManifiesto(String xml) {
  var salida = xml;
  if (!salida.contains('android:scheme="$_esquema"')) {
    final i = salida.indexOf('</activity>');
    if (i < 0) throw const FormatException('No encontré la actividad principal en AndroidManifest.xml.');
    salida = '''${salida.substring(0, i)}$_filtroYAtajos        ${salida.substring(i)}''';
  }
  if (!salida.contains('android:scheme="https"')) {
    final q = salida.indexOf('<queries>');
    if (q >= 0) {
      // Flutter ya trae un bloque <queries>: se añade dentro.
      final fin = q + '<queries>'.length;
      salida = '${salida.substring(0, fin)}\n${_consultaHttps}${salida.substring(fin)}';
    } else {
      final i = salida.indexOf('<application');
      if (i < 0) throw const FormatException('No encontré <application> en AndroidManifest.xml.');
      salida = '${salida.substring(0, i)}<queries>\n${_consultaHttps}    </queries>\n    ${salida.substring(i)}';
    }
  }
  if (!salida.contains('android.speech.RecognitionService')) {
    final fin = salida.indexOf('<queries>') + '<queries>'.length;
    salida = '${salida.substring(0, fin)}\n$_consultaVoz${salida.substring(fin)}';
  }
  for (final permiso in _permisos) {
    if (!salida.contains('android:name="$permiso"')) {
      final i = salida.indexOf('<application');
      salida = '${salida.substring(0, i)}<uses-permission android:name="$permiso"/>\n    ${salida.substring(i)}';
    }
  }
  if (!salida.contains('SCHEDULE_EXACT_ALARM')) {
    final i = salida.indexOf('<application');
    salida = '${salida.substring(0, i)}$_permisoAlarmaExacta\n    ${salida.substring(i)}';
  }
  if (!salida.contains('ScheduledNotificationReceiver')) {
    final i = salida.indexOf('</application>');
    if (i < 0) throw const FormatException('No encontré </application> en AndroidManifest.xml.');
    salida = '${salida.substring(0, i)}$_receptoresRecordatorios    ${salida.substring(i)}';
  }
  if (!salida.contains('.actualizaciones"')) {
    final i = salida.indexOf('</application>');
    if (i < 0) throw const FormatException('No encontré </application> en AndroidManifest.xml.');
    salida = '${salida.substring(0, i)}$_proveedorActualizaciones    ${salida.substring(i)}';
  }
  final app = salida.indexOf('<application');
  final etiqueta = RegExp(r'android:label="[^"]*"').firstMatch(salida.substring(app));
  if (etiqueta != null) {
    final desde = app + etiqueta.start, hasta = app + etiqueta.end;
    salida = '${salida.substring(0, desde)}android:label="Pendientes"${salida.substring(hasta)}';
  }
  return salida;
}

/// Atajos estáticos y capacidades del Asistente (acciones de la app).
String atajosXml(String id) => '''<?xml version="1.0" encoding="utf-8"?>
<shortcuts xmlns:android="http://schemas.android.com/apk/res/android">

    <!-- "Ok Google, crea un pendiente en Pendientes" -->
    <capability android:name="actions.intent.CREATE_THING">
        <intent
            android:action="android.intent.action.VIEW"
            android:targetPackage="$id"
            android:targetClass="$id.MainActivity">
            <url-template android:value="$_esquema://nuevo{?tarea}"/>
            <parameter android:name="thing.name" android:key="tarea" android:mimeType="https://schema.org/Text"/>
        </intent>
    </capability>

    <!-- "Ok Google, abre la lista en Pendientes" -->
    <capability android:name="actions.intent.OPEN_APP_FEATURE">
        <intent
            android:action="android.intent.action.VIEW"
            android:targetPackage="$id"
            android:targetClass="$id.MainActivity">
            <url-template android:value="$_esquema://abrir{?seccion}"/>
            <parameter android:name="feature" android:key="seccion" android:mimeType="https://schema.org/Text"/>
        </intent>
    </capability>

    <!-- Atajos al mantener pulsado el ícono de la app -->
    <shortcut
        android:shortcutId="nuevo"
        android:enabled="true"
        android:shortcutShortLabel="@string/atajo_nuevo_corto"
        android:shortcutLongLabel="@string/atajo_nuevo_largo">
        <intent
            android:action="android.intent.action.VIEW"
            android:data="$_esquema://nuevo"
            android:targetPackage="$id"
            android:targetClass="$id.MainActivity"/>
    </shortcut>
    <shortcut
        android:shortcutId="hoy"
        android:enabled="true"
        android:shortcutShortLabel="@string/atajo_hoy_corto"
        android:shortcutLongLabel="@string/atajo_hoy_largo">
        <intent
            android:action="android.intent.action.VIEW"
            android:data="$_esquema://abrir?seccion=hoy"
            android:targetPackage="$id"
            android:targetClass="$id.MainActivity"/>
    </shortcut>
</shortcuts>
''';

const textosXml = '''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="atajo_nuevo_corto">Nuevo pendiente</string>
    <string name="atajo_nuevo_largo">Crear un pendiente nuevo</string>
    <string name="atajo_hoy_corto">Hoy</string>
    <string name="atajo_hoy_largo">Ver los pendientes de hoy</string>
</resources>
''';

void main() {
  final android = Directory('android/app');
  if (!android.existsSync()) {
    stderr.writeln('No existe android/app. Ejecuta primero: flutter create .');
    exit(1);
  }
  final gradle = ['build.gradle.kts', 'build.gradle']
      .map((n) => File('android/app/$n'))
      .firstWhere((f) => f.existsSync(), orElse: () => File(''));
  final id = gradle.path.isEmpty ? null : leerApplicationId(gradle.readAsStringSync());
  if (id == null) {
    stderr.writeln('No encontré el applicationId en android/app/build.gradle.');
    exit(1);
  }
  final res = 'android/app/src/main/res';
  Directory('$res/xml').createSync(recursive: true);
  Directory('$res/values').createSync(recursive: true);
  File('$res/xml/shortcuts.xml').writeAsStringSync(atajosXml(id));
  File('$res/values/pendientes_atajos.xml').writeAsStringSync(textosXml);
  File('$res/xml/rutas_actualizacion.xml').writeAsStringSync(rutasActualizacionXml);
  final manifiesto = File('android/app/src/main/AndroidManifest.xml');
  manifiesto.writeAsStringSync(parcharManifiesto(manifiesto.readAsStringSync()));
  stdout.writeln('Listo. applicationId: $id');
  stdout.writeln('Si MainActivity está en otro paquete, ajusta targetClass en shortcuts.xml.');
}
