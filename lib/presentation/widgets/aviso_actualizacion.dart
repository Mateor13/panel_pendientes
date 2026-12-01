import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/actualizacion_notifier.dart';
import '../theme/tema.dart';

/// Franja arriba de la pantalla principal cuando hay una versión nueva de la app.
class AvisoActualizacion extends StatelessWidget {
  const AvisoActualizacion({super.key});

  @override
  Widget build(BuildContext context) {
    final a = context.watch<ActualizacionNotifier>();
    if (!a.visible) return const SizedBox(width: double.infinity);
    final esquema = Theme.of(context).colorScheme;
    final nueva = a.nueva;
    final detalle = [if (nueva != null) nueva.version, if (nueva != null) nueva.tamanoLegible]
        .where((s) => s.isNotEmpty)
        .join(' · ');

    final (String texto, Widget? boton) = switch (a.estado) {
      EstadoActualizacion.disponible => (
          'Hay una versión nueva de la app${detalle.isEmpty ? '' : ' ($detalle)'}.',
          FilledButton(onPressed: a.actualizar, child: const Text('Actualizar')),
        ),
      EstadoActualizacion.sinPermiso => (
          'Android pide permiso la primera vez: activa «Permitir de esta fuente» para Pendientes y vuelve a la app.',
          TextButton(onPressed: a.actualizar, child: const Text('Abrir ajuste')),
        ),
      EstadoActualizacion.descargando => ('Descargando la versión nueva… ${(a.avance * 100).round()}%', null),
      EstadoActualizacion.instalando => (
          'Confirma la instalación en la ventana de Android.',
          TextButton(onPressed: a.actualizar, child: const Text('Otra vez')),
        ),
      EstadoActualizacion.error => (
          a.error ?? 'No se pudo actualizar.',
          TextButton(onPressed: a.actualizar, child: const Text('Reintentar')),
        ),
      EstadoActualizacion.alDia => ('', null),
    };

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
      decoration: BoxDecoration(color: esquema.primaryContainer, borderRadius: BorderRadius.circular(Medidas.radio)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.system_update_rounded, color: esquema.onPrimaryContainer, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(texto, style: TextStyle(color: esquema.onPrimaryContainer))),
              if (boton != null) ...[const SizedBox(width: 6), boton],
              if (a.estado != EstadoActualizacion.descargando)
                IconButton(
                  tooltip: 'Más tarde',
                  icon: Icon(Icons.close_rounded, size: 18, color: esquema.onPrimaryContainer),
                  onPressed: a.descartar,
                ),
            ],
          ),
          if (a.estado == EstadoActualizacion.descargando)
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 8, 4),
              child: LinearProgressIndicator(
                  value: a.avance == 0 ? null : a.avance, borderRadius: BorderRadius.circular(4)),
            ),
        ],
      ),
    );
  }
}
