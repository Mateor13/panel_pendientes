import 'checklist_item.dart';
import 'persona.dart';

/// Campos que se pueden cambiar de un pendiente. Los nulos no se tocan.
class CambiosPendiente {
  const CambiosPendiente({
    this.estado,
    this.fecha,
    this.hora,
    this.checklist,
    this.prioridad,
    this.responsables,
    this.locales,
  });

  final String? estado;
  final DateTime? fecha;
  final String? hora;
  final List<ChecklistItem>? checklist;
  final String? prioridad;
  final List<Persona>? responsables;
  final List<String>? locales;

  bool get vacio =>
      estado == null &&
      fecha == null &&
      hora == null &&
      checklist == null &&
      prioridad == null &&
      responsables == null &&
      locales == null;
}
