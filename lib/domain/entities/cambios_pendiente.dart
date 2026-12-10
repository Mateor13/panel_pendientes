import 'bloqueo.dart';
import 'checklist_item.dart';
import 'pendiente.dart';
import 'persona.dart';
import 'personal.dart';

/// Campos que se pueden cambiar de un pendiente. Los nulos no se tocan.
/// Para vaciar un texto se manda '' (hora, hora de fin, notas); para quitar la fecha, [quitarFecha];
/// para quitar el bloqueo, [quitarBloqueo].
class CambiosPendiente {
  const CambiosPendiente({
    this.tarea,
    this.estado,
    this.fecha,
    this.quitarFecha = false,
    this.hora,
    this.horaFin,
    this.notas,
    this.checklist,
    this.prioridad,
    this.responsables,
    this.locales,
    this.etiquetas,
    this.bloqueo,
    this.quitarBloqueo = false,
    this.avisos,
  });

  /// Nombre nuevo de la tarea.
  final String? tarea;
  final String? estado;
  final DateTime? fecha;
  final bool quitarFecha;
  final String? hora;
  final String? horaFin;
  final String? notas;
  final List<ChecklistItem>? checklist;
  final String? prioridad;
  final List<Persona>? responsables;
  final List<String>? locales;
  final List<String>? etiquetas;
  final Bloqueo? bloqueo;
  final bool quitarBloqueo;

  /// Recordatorios propios ([] = quitarlos y usar el ajuste general).
  final List<Duration>? avisos;

  bool get vacio =>
      tarea == null &&
      estado == null &&
      fecha == null &&
      !quitarFecha &&
      hora == null &&
      horaFin == null &&
      notas == null &&
      checklist == null &&
      prioridad == null &&
      responsables == null &&
      locales == null &&
      etiquetas == null &&
      bloqueo == null &&
      !quitarBloqueo &&
      avisos == null;

  /// Cómo queda el pendiente con estos cambios (para mostrarlo antes de que responda el servidor).
  Pendiente aplicarA(Pendiente p, Personal personal) {
    final nombres = responsables?.map((r) => r.nombre).toList();
    return p.copyWith(
      tarea: tarea?.trim(),
      estado: estado,
      fecha: fecha,
      quitarFecha: quitarFecha,
      hora: hora,
      horaFin: horaFin,
      notas: notas,
      checklist: checklist,
      prioridad: prioridad,
      responsables: nombres,
      grupo: nombres == null ? null : personal.grupoDe(nombres),
      involucradas: nombres == null ? null : personal.involucradas(nombres).map((x) => x.nombre).toList(),
      local: locales == null ? null : unirLocales(locales!),
      etiquetas: etiquetas,
      bloqueo: bloqueo,
      quitarBloqueo: quitarBloqueo,
      avisos: avisos,
    );
  }
}
