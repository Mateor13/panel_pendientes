import '../entities/actualizacion.dart';

/// Actualizar la APK desde Vercel. En la web (o sin dirección del sitio) no hace nada.
abstract class ActualizacionesRepository {
  /// La app puede actualizarse sola (APK de Android con la dirección del sitio).
  bool get disponible;

  /// Versión instalada, p. ej. «1.3.1 (7)»; null si no se puede saber (web).
  Future<String?> versionInstalada();

  /// La versión nueva para este teléfono, o null si ya está al día.
  Future<Actualizacion?> buscar();

  /// Android exige permitir "instalar apps de esta fuente" una vez por teléfono.
  Future<bool> puedeInstalar();
  Future<void> pedirPermiso();

  /// Descarga la APK (avisando el avance de 0 a 1) y abre el instalador de Android.
  Future<void> descargarEInstalar(Actualizacion a, void Function(double avance) alAvanzar);
}
