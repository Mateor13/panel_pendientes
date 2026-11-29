import '../../core/utils/fechas.dart';
import '../entities/pendiente.dart';
import '../entities/personal.dart';

/// Lo que hay que mirar hoy, más un resumen de la semana y la carga por persona.
class ResumenHoy {
  const ResumenHoy({
    required this.vencidos,
    required this.paraHoy,
    required this.altaSinFecha,
    required this.estancados,
    required this.paraRetomar,
    required this.abiertos,
    required this.completadosSemana,
    required this.atrasados,
    required this.cargaPorPersona,
  });

  final List<Pendiente> vencidos;
  final List<Pendiente> paraHoy;
  final List<Pendiente> altaSinFecha;
  final List<Pendiente> estancados;

  /// Bloqueados cuya dependencia ya terminó.
  final List<Pendiente> paraRetomar;
  final int abiertos;

  /// Completados cuyo último cambio fue en los últimos 7 días.
  final int completadosSemana;
  final int atrasados;
  final Map<String, int> cargaPorPersona;

  bool get sinUrgencias =>
      vencidos.isEmpty && paraHoy.isEmpty && altaSinFecha.isEmpty && estancados.isEmpty && paraRetomar.isEmpty;
}

enum NivelCarga { ligera, media, alta }

/// Verde hasta 5 abiertos, ámbar hasta 10 y rojo más de 10.
NivelCarga nivelDeCarga(int abiertos) =>
    abiertos > 10 ? NivelCarga.alta : (abiertos > 5 ? NivelCarga.media : NivelCarga.ligera);

/// [urgentes] son los pendientes que se muestran (ya filtrados por persona); [todos] sirve para el equipo completo.
ResumenHoy calcularResumenHoy(List<Pendiente> urgentes, List<Pendiente> todos, DateTime ahora, Personal personal) {
  final hoy = soloDia(ahora);
  final abiertas = urgentes.where((p) => p.estaAbierta).toList();
  bool antes(Pendiente p) => p.fecha != null && soloDia(p.fecha!).isBefore(hoy);

  final vencidos = abiertas.where(antes).toList()..sort((a, b) => a.fecha!.compareTo(b.fecha!));
  final paraHoy = abiertas.where((p) => p.fecha != null && mismoDia(p.fecha!, hoy)).toList()
    ..sort((a, b) {
      if (a.hora.isEmpty != b.hora.isEmpty) return a.hora.isEmpty ? 1 : -1;
      return a.hora.compareTo(b.hora);
    });
  final altaSinFecha = abiertas.where((p) => p.fecha == null && p.prioridad.toLowerCase() == 'alta').toList();
  final estancados = abiertas.where((p) => p.estaEstancada(hoy) && !antes(p)).toList()
    ..sort((a, b) => b.diasSinCambio(hoy)!.compareTo(a.diasSinCambio(hoy)!));

  final porNombre = {for (final p in todos) p.tarea.toLowerCase(): p};
  final paraRetomar = abiertas.where((p) {
    final dep = p.bloqueo?.dependeDe ?? '';
    return p.estaBloqueada && dep.isNotEmpty && (porNombre[dep.toLowerCase()]?.estaCompletada ?? false);
  }).toList();

  final abiertasTodas = todos.where((p) => p.estaAbierta).toList();
  final carga = {
    for (final persona in personal.personas)
      persona.nombre:
          abiertasTodas.where((p) => p.perteneceA(persona.nombre) || p.involucradas.contains(persona.nombre)).length,
  };
  final limite = hoy.subtract(const Duration(days: 7));
  return ResumenHoy(
    vencidos: vencidos,
    paraHoy: paraHoy,
    altaSinFecha: altaSinFecha,
    estancados: estancados,
    paraRetomar: paraRetomar,
    abiertos: abiertasTodas.length,
    completadosSemana: todos
        .where((p) => p.estaCompletada && p.ultimoCambio != null && !soloDia(p.ultimoCambio!).isBefore(limite))
        .length,
    atrasados: abiertasTodas.where(antes).length,
    cargaPorPersona: carga,
  );
}
