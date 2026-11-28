import '../../core/utils/fechas.dart';
import '../entities/accion_externa.dart';

/// Esquema de los enlaces de la app: `panelpendientes://nuevo?tarea=…&fecha=2026-12-02` y
/// `panelpendientes://abrir?seccion=hoy|calendario|lista|tablero`.
const esquemaApp = 'panelpendientes';

String _sinTildes(String s) {
  const de = 'áéíóúñ';
  const a = 'aeioun';
  final b = StringBuffer();
  for (final c in s.toLowerCase().runes) {
    final ch = String.fromCharCode(c);
    final i = de.indexOf(ch);
    b.write(i >= 0 ? a[i] : ch);
  }
  return b.toString().trim();
}

/// El Asistente manda la sección tal como la dijo la persona ("pendientes de hoy", "la agenda"…).
Seccion? seccionDesdeTexto(String texto) {
  final t = _sinTildes(texto);
  if (t.isEmpty) return null;
  if (t.contains('hoy')) return Seccion.hoy;
  if (t.contains('calend') || t.contains('agenda')) return Seccion.calendario;
  if (t.contains('tabler') || t.contains('kanban')) return Seccion.tablero;
  if (t.contains('lista') || t.contains('todos')) return Seccion.lista;
  return null;
}

/// Convierte un enlace en una acción. Devuelve null si no es de esta app o no se entiende.
AccionExterna? interpretarEnlace(Uri enlace) {
  if (enlace.scheme != esquemaApp) return null;
  final q = enlace.queryParameters;
  switch (enlace.host) {
    case 'nuevo':
      final tarea = (q['tarea'] ?? '').trim();
      return NuevoPorEnlace(
        tarea: tarea.length > 200 ? tarea.substring(0, 200) : tarea,
        fecha: parsearFechaIso(q['fecha']),
      );
    case 'abrir':
      final s = seccionDesdeTexto(q['seccion'] ?? '');
      return AbrirSeccion(s ?? Seccion.hoy);
    default:
      return null;
  }
}
