import 'configuracion.dart';
import 'personal.dart';
import 'pendiente.dart';

class Panel {
  const Panel({required this.pendientes, required this.configuracion, this.personal = Personal.base});

  final List<Pendiente> pendientes;
  final Configuracion configuracion;
  final Personal personal;

  Panel conPendientes(List<Pendiente> nuevos) =>
      Panel(pendientes: nuevos, configuracion: configuracion, personal: personal);
}
