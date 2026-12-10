import '../../core/utils/fechas.dart';
import 'pendiente.dart';

/// Si el teléfono avisa de los pendientes con fecha, y con cuánta antelación. Se guarda en el dispositivo.
class AjusteRecordatorio {
  const AjusteRecordatorio({this.activo = false, this.antelacion = const Duration(hours: 24)});

  final bool activo;
  final Duration antelacion;

  /// Las opciones fijas; cualquier otra antelación es «personalizada».
  static const opciones = [Duration(hours: 1), Duration(hours: 24), Duration(hours: 48)];

  /// Lo más lejos que se puede elegir en «personalizado».
  static const maxima = Duration(days: 30);

  bool get esPersonalizado => !opciones.contains(antelacion);

  AjusteRecordatorio copyWith({bool? activo, Duration? antelacion}) =>
      AjusteRecordatorio(activo: activo ?? this.activo, antelacion: antelacion ?? this.antelacion);
}

/// «1 hora antes», «24 horas antes», «3 días antes», «30 minutos antes».
String describirAntelacion(Duration d) {
  final min = d.inMinutes;
  if (min % (60 * 24) == 0 && min >= 72 * 60) {
    final dias = min ~/ (60 * 24);
    return '$dias días antes';
  }
  if (min % 60 == 0) {
    final h = min ~/ 60;
    return h == 1 ? '1 hora antes' : '$h horas antes';
  }
  return min == 1 ? '1 minuto antes' : '$min minutos antes';
}

/// Versión corta para chips: «48 h», «30 min», «3 días».
String antelacionCorta(Duration d) {
  final min = d.inMinutes;
  if (min % (60 * 24) == 0 && min >= 72 * 60) return '${min ~/ (60 * 24)} días';
  if (min % 60 == 0) return '${min ~/ 60} h';
  if (min > 60) return '${min ~/ 60} h ${min % 60} min';
  return '$min min';
}

/// Recordatorios que se ofrecen para un pendiente (además de «Personalizado»).
const avisosSugeridos = [
  Duration(hours: 48),
  Duration(hours: 24),
  Duration(minutes: 30),
  Duration(minutes: 15),
  Duration(minutes: 10),
  Duration(minutes: 5),
];

/// Cuántos recordatorios puede tener un pendiente (igual que en el Apps Script).
const maximoAvisosPorPendiente = 6;

/// Un aviso programado en el teléfono.
class Recordatorio {
  const Recordatorio({required this.id, required this.titulo, required this.cuerpo, required this.cuando});

  final int id;
  final String titulo;
  final String cuerpo;
  final DateTime cuando;
}

/// Hora que se toma para un pendiente que tiene fecha pero no hora.
const horaSinHora = 9;

/// Cuántos avisos se programan como mucho (los más próximos).
const maximoRecordatorios = 60;

/// Momento del pendiente: su fecha y hora, o la fecha a las [horaSinHora] si no tiene hora.
DateTime? momentoDe(Pendiente p) {
  final f = p.fecha;
  if (f == null) return null;
  final partes = p.hora.split(':');
  final h = partes.length == 2 ? int.tryParse(partes[0]) : null;
  final m = partes.length == 2 ? int.tryParse(partes[1]) : null;
  if (h == null || m == null) return DateTime(f.year, f.month, f.day, horaSinHora);
  return DateTime(f.year, f.month, f.day, h, m);
}

/// Avisos para los pendientes abiertos de [yo] con fecha, solo los que todavía no pasaron, ordenados y como
/// mucho [maximo]. Un pendiente con avisos propios ([Pendiente.avisos]) usa esos; los demás, [antelacion]
/// (null = el ajuste general está apagado y solo cuentan los avisos propios).
List<Recordatorio> calcularRecordatorios(
  List<Pendiente> pendientes,
  String yo,
  Duration? antelacion,
  DateTime ahora, {
  int maximo = maximoRecordatorios,
}) {
  final candidatos = <(Pendiente, DateTime, DateTime)>[];
  for (final p in pendientes) {
    if (!p.estaAbierta || !p.perteneceA(yo)) continue;
    final momento = momentoDe(p);
    if (momento == null) continue;
    final antelaciones = p.avisos.isNotEmpty ? p.avisos : [if (antelacion != null) antelacion];
    for (final a in antelaciones) {
      final cuando = momento.subtract(a);
      if (cuando.isAfter(ahora)) candidatos.add((p, momento, cuando));
    }
  }
  candidatos.sort((a, b) => a.$3.compareTo(b.$3));
  return [
    for (var i = 0; i < candidatos.length && i < maximo; i++)
      Recordatorio(
        id: i + 1,
        titulo: candidatos[i].$1.tarea,
        cuerpo: _cuerpo(candidatos[i].$1, candidatos[i].$2, candidatos[i].$3),
        cuando: candidatos[i].$3,
      ),
  ];
}

const _diasSemana = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];

/// «Hoy a las 17:00», «Mañana (sin hora)», «El viernes 12 dic a las 10:30» (visto desde cuando suena el aviso).
String _cuerpo(Pendiente p, DateTime momento, DateTime aviso) {
  final dias = soloDia(momento).difference(soloDia(aviso)).inDays;
  final dia = switch (dias) {
    0 => 'Hoy',
    1 => 'Mañana',
    2 => 'Pasado mañana',
    _ => 'El ${_diasSemana[momento.weekday - 1]} ${fechaCorta(momento)}',
  };
  final hora = p.hora.isEmpty ? ' (sin hora)' : ' a las ${horaTexto(momento.hour, momento.minute)}';
  final lugar = p.local.isEmpty ? '' : ' · ${p.local}';
  return '$dia$hora$lugar';
}
