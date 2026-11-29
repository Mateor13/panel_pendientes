import '../entities/pendiente.dart';

/// Cifras para tener el control del panel (sobre los pendientes visibles).
class Metricas {
  const Metricas({
    required this.total,
    required this.abiertos,
    required this.completados,
    required this.vencidos,
    required this.paraHoy,
    required this.proximos7,
    required this.sinFecha,
    required this.sinResponsable,
    required this.bloqueados,
    required this.estancados,
    required this.altaAbiertas,
    required this.porEstado,
    required this.porPrioridad,
    required this.porLocal,
    required this.porDia,
    required this.pasos,
    required this.pasosHechos,
    required this.diasPromedioSinCambio,
  });

  final int total;
  final int abiertos;
  final int completados;
  final int vencidos;
  final int paraHoy;

  /// Abiertos con fecha entre mañana y dentro de 7 días.
  final int proximos7;
  final int sinFecha;
  final int sinResponsable;
  final int bloqueados;
  final int estancados;
  final int altaAbiertas;

  /// Todos los pendientes por estado, en el orden del panel ("Sin estado" al final).
  final Map<String, int> porEstado;

  /// Abiertos por prioridad.
  final Map<String, int> porPrioridad;

  /// Abiertos por local, de más a menos (un pendiente con varios locales cuenta en cada uno).
  final Map<String, int> porLocal;

  /// Abiertos con fecha hoy y en cada uno de los 7 días siguientes (0 = hoy, 7 = dentro de una semana).
  final List<int> porDia;

  /// Pasos de checklist de los abiertos.
  final int pasos;
  final int pasosHechos;

  /// Días promedio sin cambios de los abiertos con historial (null si no hay historial).
  final double? diasPromedioSinCambio;

  /// Completados sobre el total (0..1).
  double get cumplimiento => total == 0 ? 0 : completados / total;

  /// Abiertos vencidos sobre los abiertos con fecha (0..1): cuánto de lo agendado va atrasado.
  double get atraso {
    final conFecha = abiertos - sinFecha;
    return conFecha <= 0 ? 0 : vencidos / conFecha;
  }
}

Metricas calcularMetricas(List<Pendiente> lista, DateTime ahora, {List<String> estados = const []}) {
  final hoy = DateTime(ahora.year, ahora.month, ahora.day);
  final abiertos = lista.where((p) => p.estaAbierta).toList();
  int dias(Pendiente p) => DateTime(p.fecha!.year, p.fecha!.month, p.fecha!.day).difference(hoy).inDays;

  final porEstado = <String, int>{for (final e in estados) e: 0};
  for (final p in lista) {
    final e = p.estado.isEmpty ? 'Sin estado' : p.estado;
    porEstado[e] = (porEstado[e] ?? 0) + 1;
  }
  porEstado.removeWhere((_, n) => n == 0);
  if (porEstado.containsKey('Sin estado')) porEstado['Sin estado'] = porEstado.remove('Sin estado')!;

  final porPrioridad = <String, int>{};
  for (final p in abiertos) {
    final k = p.prioridad.isEmpty ? 'Sin prioridad' : p.prioridad;
    porPrioridad[k] = (porPrioridad[k] ?? 0) + 1;
  }

  final locales = <String, int>{};
  for (final p in abiertos) {
    final ls = p.locales.isEmpty ? const ['Sin local'] : p.locales;
    for (final l in ls) {
      locales[l] = (locales[l] ?? 0) + 1;
    }
  }
  final porLocal = Map.fromEntries(locales.entries.toList()..sort((a, b) => b.value.compareTo(a.value)));

  final porDia = List.filled(8, 0);
  for (final p in abiertos) {
    if (p.fecha == null) continue;
    final d = dias(p);
    if (d >= 0 && d < 8) porDia[d]++;
  }

  final conHistorial = abiertos.map((p) => p.diasSinCambio(ahora)).whereType<int>().toList();

  return Metricas(
    total: lista.length,
    abiertos: abiertos.length,
    completados: lista.where((p) => p.estaCompletada).length,
    vencidos: abiertos.where((p) => p.estaVencida(ahora)).length,
    paraHoy: porDia[0],
    proximos7: abiertos.where((p) => p.fecha != null && dias(p) >= 1 && dias(p) <= 7).length,
    sinFecha: abiertos.where((p) => p.fecha == null).length,
    sinResponsable: abiertos.where((p) => p.responsables.isEmpty).length,
    bloqueados: abiertos.where((p) => p.estaBloqueada).length,
    estancados: abiertos.where((p) => p.estaEstancada(ahora)).length,
    altaAbiertas: abiertos.where((p) => p.prioridad.toLowerCase() == 'alta').length,
    porEstado: porEstado,
    porPrioridad: porPrioridad,
    porLocal: porLocal,
    porDia: porDia,
    pasos: abiertos.fold(0, (a, p) => a + p.checklist.length),
    pasosHechos: abiertos.fold(0, (a, p) => a + p.pasosHechos),
    diasPromedioSinCambio: conHistorial.isEmpty ? null : conHistorial.reduce((a, b) => a + b) / conHistorial.length,
  );
}
