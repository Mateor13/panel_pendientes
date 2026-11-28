import '../../core/utils/fechas.dart';
import '../entities/pendiente.dart';
import '../entities/personal.dart';

enum AgruparPor {
  ninguno('Sin agrupar'),
  estado('Estado'),
  persona('Persona'),
  local('Local'),
  prioridad('Prioridad'),
  etiqueta('Etiqueta'),
  fecha('Fecha');

  const AgruparPor(this.etiqueta);
  final String etiqueta;
}

String _etiquetaDe(Pendiente p, AgruparPor modo, DateTime hoy) {
  switch (modo) {
    case AgruparPor.ninguno:
      return '';
    case AgruparPor.estado:
      return p.estado.isEmpty ? 'Sin estado' : p.estado;
    case AgruparPor.persona:
      return p.grupo;
    case AgruparPor.local:
      return p.local.isEmpty ? 'Sin local' : p.local;
    case AgruparPor.prioridad:
      return p.prioridad.isEmpty ? 'Sin prioridad' : p.prioridad;
    case AgruparPor.etiqueta:
      return p.etiquetas.isEmpty ? 'Sin etiqueta' : '#${p.etiquetas.first}';
    case AgruparPor.fecha:
      final f = p.fecha;
      if (f == null) return 'Sin fecha';
      final dia = soloDia(f);
      if (dia.isBefore(hoy)) return p.estaAbierta ? 'Vencidos' : 'Pasados';
      if (dia == hoy) return 'Hoy';
      if (dia.isBefore(hoy.add(const Duration(days: 7)))) return 'Próximos 7 días';
      return 'Más adelante';
  }
}

List<String> _ordenFijo(AgruparPor modo, List<String> estados, Personal personal) {
  switch (modo) {
    case AgruparPor.estado:
      return [...estados, 'Sin estado'];
    case AgruparPor.persona:
      return [...personal.personas.map((p) => p.nombre), Personal.compartidas];
    case AgruparPor.prioridad:
      return const ['Alta', 'Medio', 'Bajo'];
    case AgruparPor.fecha:
      return const ['Vencidos', 'Hoy', 'Próximos 7 días', 'Más adelante', 'Sin fecha', 'Pasados'];
    default:
      return const [];
  }
}

/// Agrupa conservando el orden de los elementos dentro de cada grupo.
/// Los grupos salen en un orden con sentido (estados del panel, personas, prioridad, fechas…) y "Sin …" al final.
Map<String, List<Pendiente>> agruparPendientes(
  List<Pendiente> lista,
  AgruparPor modo,
  DateTime ahora, {
  List<String> estados = const [],
  Personal personal = Personal.base,
}) {
  if (modo == AgruparPor.ninguno) return {'': lista};
  final hoy = soloDia(ahora);
  final grupos = <String, List<Pendiente>>{};
  for (final p in lista) {
    grupos.putIfAbsent(_etiquetaDe(p, modo, hoy), () => []).add(p);
  }
  final fijo = _ordenFijo(modo, estados, personal);
  int pos(String n) {
    final i = fijo.indexOf(n);
    return i < 0 ? 999 : i;
  }

  final nombres = grupos.keys.toList()
    ..sort((a, b) {
      final d = pos(a).compareTo(pos(b));
      if (d != 0) return d;
      final sa = a.startsWith('Sin '), sb = b.startsWith('Sin ');
      if (sa != sb) return sa ? 1 : -1;
      return a.compareTo(b);
    });
  return {for (final n in nombres) n: grupos[n]!};
}
