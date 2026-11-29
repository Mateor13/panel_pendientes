const List<String> mesesCortos = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

/// Convierte "2026-12-02" en fecha local. Devuelve null si está vacío o es inválido.
DateTime? parsearFechaIso(String? texto) {
  if (texto == null || texto.isEmpty) return null;
  final partes = texto.split('-');
  if (partes.length != 3) return null;
  final y = int.tryParse(partes[0]);
  final m = int.tryParse(partes[1]);
  final d = int.tryParse(partes[2]);
  if (y == null || m == null || d == null) return null;
  final fecha = DateTime(y, m, d);
  return fecha.month == m ? fecha : null;
}

String fechaIso(DateTime fecha) =>
    '${fecha.year.toString().padLeft(4, '0')}-${fecha.month.toString().padLeft(2, '0')}-${fecha.day.toString().padLeft(2, '0')}';

DateTime soloDia(DateTime fecha) => DateTime(fecha.year, fecha.month, fecha.day);

bool mismoDia(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

String fechaCorta(DateTime fecha) => '${fecha.day} ${mesesCortos[fecha.month - 1]}';

String horaTexto(int hora, int minuto) => '${hora.toString().padLeft(2, '0')}:${minuto.toString().padLeft(2, '0')}';
