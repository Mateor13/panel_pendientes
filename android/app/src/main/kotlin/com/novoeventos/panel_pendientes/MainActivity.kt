package com.novoeventos.panel_pendientes

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Canal para actualizar la app desde Vercel: la parte Dart descarga la APK y aquí se abre el instalador
 * de Android (el usuario confirma; Android no deja instalar en silencio fuera de la Play Store).
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "panel_pendientes/actualizar")
            .setMethodCallHandler { llamada, resultado ->
                try {
                    when (llamada.method) {
                        "info" -> resultado.success(info())
                        "puedeInstalar" -> resultado.success(puedeInstalar())
                        "pedirPermiso" -> {
                            pedirPermiso()
                            resultado.success(null)
                        }
                        "instalar" -> {
                            instalar(llamada.argument<String>("ruta") ?: "")
                            resultado.success(null)
                        }
                        else -> resultado.notImplemented()
                    }
                } catch (e: Exception) {
                    resultado.error("actualizar", e.message, null)
                }
            }
    }

    /** Versión instalada, arquitecturas del teléfono (la preferida primero) y carpeta para la descarga. */
    private fun info(): Map<String, Any> {
        val paquete = packageManager.getPackageInfo(packageName, 0)
        val codigo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            paquete.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            paquete.versionCode.toLong()
        }
        val carpeta = File(cacheDir, "actualizaciones").apply { mkdirs() }
        return mapOf(
            "version" to (paquete.versionName ?: ""),
            "codigo" to codigo,
            "abis" to Build.SUPPORTED_ABIS.toList(),
            "carpeta" to carpeta.absolutePath,
        )
    }

    private fun puedeInstalar(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O || packageManager.canRequestPackageInstalls()

    /** Abre el ajuste "Instalar apps desconocidas" de esta app (solo hace falta la primera vez). */
    private fun pedirPermiso() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        startActivity(
            Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName"))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        )
    }

    private fun instalar(ruta: String) {
        val archivo = File(ruta)
        val carpeta = File(cacheDir, "actualizaciones")
        // Solo se instala lo que la propia app descargó en su carpeta de actualizaciones.
        require(archivo.exists() && archivo.canonicalPath.startsWith(carpeta.canonicalPath + File.separator)) {
            "No encuentro la actualización descargada."
        }
        val uri = FileProvider.getUriForFile(this, "$packageName.actualizaciones", archivo)
        startActivity(
            Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
        )
    }
}
