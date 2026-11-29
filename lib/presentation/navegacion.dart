import 'package:flutter/material.dart';

import '../domain/entities/nuevo_pendiente.dart';
import 'pages/detalle_page.dart';
import 'pages/formulario_page.dart';
import 'theme/tema.dart';

/// Abre el detalle de un pendiente. En pantallas anchas sale como panel lateral
/// (la "vista previa" de Notion) sin perder de vista el tablero o el calendario.
Future<void> abrirDetalle(BuildContext context, String tarea) => _abrir(context, DetallePage(tarea: tarea), ancho: 620);

/// Abre el formulario de un pendiente nuevo (en pantallas anchas, como panel lateral).
Future<void> abrirFormulario(BuildContext context, {DateTime? fecha, NuevoPendiente? inicial, bool esCopia = false}) =>
    _abrir(context, FormularioPage(fechaInicial: fecha, inicial: inicial, esCopia: esCopia), ancho: 560);

Future<void> _abrir(BuildContext context, Widget pagina, {required double ancho}) {
  if (!esAmplio(context)) {
    return Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => pagina));
  }
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cerrar',
    barrierColor: Colors.black.withAlpha(70),
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (context, _, __) => Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Material(
          elevation: 12,
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(width: ancho, height: double.infinity, child: pagina),
        ),
      ),
    ),
    transitionBuilder: (context, anim, _, hijo) {
      final curva = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
      return SlideTransition(
        position: Tween(begin: const Offset(0.25, 0), end: Offset.zero).animate(curva),
        child: FadeTransition(opacity: curva, child: hijo),
      );
    },
  );
}
