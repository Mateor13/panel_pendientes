import 'configuracion.dart';
import 'pendiente.dart';

class Panel {
  const Panel({required this.pendientes, required this.configuracion});

  final List<Pendiente> pendientes;
  final Configuracion configuracion;

  Panel conPendientes(List<Pendiente> nuevos) =>
      Panel(pendientes: nuevos, configuracion: configuracion);
}
