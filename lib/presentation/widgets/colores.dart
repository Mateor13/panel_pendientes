import 'package:flutter/material.dart';

import '../../domain/entities/personal.dart';

const _morado = Color(0xFF7C3AED);
const _paleta = <Color>[
  Color(0xFF2563EB), // Mateo
  Color(0xFFDB2777), // Joss
  Color(0xFF16A34A),
  Color(0xFFF59E0B),
  Color(0xFF0D9488),
  Color(0xFFE11D48),
  Color(0xFFCA8A04),
  Color(0xFF64748B),
];

/// Color de una persona según su posición en la lista (las nuevas reciben los siguientes colores).
Color colorDeGrupo(String grupo, Personal personal) {
  if (grupo == Personal.compartidas) return _morado;
  final i = personal.indiceDe(grupo);
  if (i < 0) return _paleta.first;
  return i < 2 ? _paleta[i] : _paleta[2 + (i - 2) % 6];
}

/// Franja de prioridad: rojo (alta), ámbar (media), verde (baja); sin color para otras.
Color colorDePrioridad(String prioridad) {
  switch (prioridad.toLowerCase()) {
    case 'alta':
      return const Color(0xFFDC2626);
    case 'medio':
      return const Color(0xFFD97706);
    case 'bajo':
      return const Color(0xFF16A34A);
    default:
      return Colors.transparent;
  }
}

const _coloresLibres = <Color>[
  Color(0xFF0EA5E9),
  Color(0xFF8B5CF6),
  Color(0xFFEC4899),
  Color(0xFF14B8A6),
  Color(0xFFF97316),
];

/// Color de un estado (como las etiquetas de Notion): los conocidos tienen su color, el resto uno fijo por nombre.
Color colorDeEstado(String estado) {
  final e = estado.toLowerCase();
  if (e.isEmpty) return const Color(0xFF94A3B8);
  if (e.contains('complet') || e.contains('hech') || e.contains('termin')) return const Color(0xFF16A34A);
  if (e.contains('bloque') || e.contains('espera')) return const Color(0xFFDC2626);
  if (e.contains('proceso') || e.contains('curso') || e.contains('haciendo')) return const Color(0xFF2563EB);
  if (e.contains('revis')) return const Color(0xFFD97706);
  if (e.contains('no inici') || e.contains('pendiente') || e.contains('por hacer')) return const Color(0xFF64748B);
  return _coloresLibres[e.codeUnits.fold<int>(0, (a, b) => a + b) % _coloresLibres.length];
}

IconData iconoDeEstado(String estado) {
  final e = estado.toLowerCase();
  if (e.contains('complet') || e.contains('hech') || e.contains('termin')) return Icons.check_circle_rounded;
  if (e.contains('bloque') || e.contains('espera')) return Icons.block_rounded;
  if (e.contains('proceso') || e.contains('curso') || e.contains('haciendo')) return Icons.timelapse_rounded;
  if (e.contains('revis')) return Icons.rate_review_rounded;
  return Icons.radio_button_unchecked_rounded;
}

/// Color de una etiqueta (#logo, #compras…): siempre el mismo para el mismo texto.
Color colorDeEtiqueta(String etiqueta) =>
    _paleta[2 + etiqueta.toLowerCase().codeUnits.fold<int>(0, (a, b) => a * 31 + b).abs() % 6];

/// Fondo suave para pastillas sobre [color], legible en claro y oscuro.
Color fondoSuave(BuildContext context, Color color) =>
    color.withAlpha(Theme.of(context).brightness == Brightness.dark ? 56 : 30);

/// Texto sobre [fondoSuave]: el mismo color, aclarado en modo oscuro.
Color textoSobreSuave(BuildContext context, Color color) => Theme.of(context).brightness == Brightness.dark
    ? Color.lerp(color, Colors.white, 0.35)!
    : Color.lerp(color, Colors.black, 0.25)!;
