import 'package:flutter/material.dart';

import '../../domain/entities/persona.dart';

Color colorDeGrupo(Grupo g) {
  switch (g) {
    case Grupo.mateo:
      return const Color(0xFF2563EB);
    case Grupo.joss:
      return const Color(0xFFDB2777);
    case Grupo.compartidas:
      return const Color(0xFF7C3AED);
  }
}
