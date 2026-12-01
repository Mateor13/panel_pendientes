/// Una versión nueva de la APK publicada en Vercel.
class Actualizacion {
  const Actualizacion({required this.version, required this.build, required this.archivo, required this.tamano});

  /// Versión visible, p. ej. «1.3.0».
  final String version;

  /// Número de compilación (lo que va después del «+» en pubspec.yaml).
  final int build;

  /// Ruta de la APK dentro del sitio, p. ej. «apk/Pendientes-1.3.0-arm64-v8a.apk».
  final String archivo;

  /// Tamaño en bytes (0 si no se conoce): sirve para el progreso y para comprobar la descarga.
  final int tamano;

  String get tamanoLegible => tamano <= 0 ? '' : '${(tamano / (1024 * 1024)).toStringAsFixed(1)} MB';

  /// El número de compilación de la app instalada. Con APK divididas por arquitectura, Flutter suma
  /// 1000 × arquitectura al versionCode (arm64 = 2000 + build), así que se queda con el resto.
  static int buildInstalado(int versionCode) => versionCode % 1000;

  /// Elige la APK para este teléfono si hay una versión más nueva que la instalada.
  /// [manifiesto] es `apk/ultima.json`: {version, build, apks: {abi: {archivo, tamano}}}.
  /// [abis] van en orden de preferencia (el primero es el nativo del teléfono).
  static Actualizacion? elegir(Map<String, dynamic> manifiesto,
      {required int versionCode, required List<String> abis}) {
    final build = manifiesto['build'];
    final apks = manifiesto['apks'];
    if (build is! num || apks is! Map) return null;
    if (build.toInt() <= buildInstalado(versionCode)) return null;
    for (final abi in abis) {
      final apk = apks[abi];
      if (apk is Map && apk['archivo'] is String && (apk['archivo'] as String).isNotEmpty) {
        final tamano = apk['tamano'];
        return Actualizacion(
          version: '${manifiesto['version'] ?? ''}',
          build: build.toInt(),
          archivo: apk['archivo'] as String,
          tamano: tamano is num ? tamano.toInt() : 0,
        );
      }
    }
    return null;
  }
}
