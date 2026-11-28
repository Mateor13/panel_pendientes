import '../../core/utils/fechas.dart';
import '../entities/pendiente.dart';

/// Pendientes de un día, ordenados por hora (los que no tienen hora, al final).
List<Pendiente> pendientesDelDia(List<Pendiente> todos, DateTime dia) {
  final lista = todos.where((p) => p.fecha != null && mismoDia(p.fecha!, dia)).toList();
  lista.sort((a, b) {
    if (a.hora.isEmpty && b.hora.isEmpty) return a.tarea.compareTo(b.tarea);
    if (a.hora.isEmpty) return 1;
    if (b.hora.isEmpty) return -1;
    return a.hora.compareTo(b.hora);
  });
  return lista;
}
