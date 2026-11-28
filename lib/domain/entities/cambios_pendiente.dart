import 'checklist_item.dart';

/// Campos que se pueden cambiar de un pendiente. Los nulos no se tocan.
class CambiosPendiente {
  const CambiosPendiente({this.estado, this.fecha, this.hora, this.checklist});

  final String? estado;
  final DateTime? fecha;
  final String? hora;
  final List<ChecklistItem>? checklist;

  bool get vacio => estado == null && fecha == null && hora == null && checklist == null;
}
