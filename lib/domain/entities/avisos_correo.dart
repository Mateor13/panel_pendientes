/// Resumen semanal por correo: llega el [dia] elegido a la [horaSemanal] con lo completado en los últimos
/// 7 días, lo atrasado y lo que vence en los próximos 7.
class AvisosCorreo {
  const AvisosCorreo({
    required this.correos,
    this.semanal = false,
    this.dia = DateTime.monday,
    this.horaSemanal = 7,
  });

  /// Correo de cada persona del personal ('' si no tiene).
  final Map<String, String> correos;
  final bool semanal;

  /// Día de la semana como [DateTime.weekday]: 1 = lunes … 7 = domingo.
  final int dia;
  final int horaSemanal;

  static const nombresDias = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];

  bool get hayCorreo => correos.values.any((c) => c.trim().isNotEmpty);

  AvisosCorreo copyWith({Map<String, String>? correos, bool? semanal, int? dia, int? horaSemanal}) => AvisosCorreo(
        correos: correos ?? this.correos,
        semanal: semanal ?? this.semanal,
        dia: dia ?? this.dia,
        horaSemanal: horaSemanal ?? this.horaSemanal,
      );
}
