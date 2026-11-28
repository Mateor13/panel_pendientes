import 'configuracion.dart';
import 'personal.dart';
import 'pendiente.dart';

class Panel {
  const Panel({
    required this.pendientes,
    required this.configuracion,
    this.personal = Personal.base,
    this.desdeCache = false,
  });

  final List<Pendiente> pendientes;
  final Configuracion configuracion;
  final Personal personal;

  /// true si no hubo conexión y se muestra la última copia guardada.
  final bool desdeCache;

  Panel conPendientes(List<Pendiente> nuevos) =>
      Panel(pendientes: nuevos, configuracion: configuracion, personal: personal, desdeCache: desdeCache);
}
