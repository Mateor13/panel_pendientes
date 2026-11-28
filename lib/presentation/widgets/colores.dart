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
