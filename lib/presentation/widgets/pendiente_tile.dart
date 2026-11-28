import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/fechas.dart';
import '../../domain/entities/pendiente.dart';
import '../state/panel_notifier.dart';
import 'colores.dart';

/// Fila de un pendiente. La franja de la izquierda muestra la prioridad.
class PendienteTile extends StatelessWidget {
  const PendienteTile({
    super.key,
    required this.pendiente,
    required this.onTap,
    this.mostrarFecha = true,
    this.onLongPress,
    this.seleccionado,
  });

  final Pendiente pendiente;
  final VoidCallback onTap;
  final bool mostrarFecha;
  final VoidCallback? onLongPress;

  /// null = no se está seleccionando; true/false = casilla marcada o no.
  final bool? seleccionado;

  @override
  Widget build(BuildContext context) {
    final p = pendiente;
    final estado = context.watch<PanelNotifier>();
    final ahora = DateTime.now();
    final vencida = p.estaVencida(ahora);
    final dias = p.diasSinCambio(ahora);
    final detalles = <String>[
      if (mostrarFecha && p.fecha != null) fechaCorta(p.fecha!),
      if (p.hora.isNotEmpty) p.hora,
      if (p.local.isNotEmpty) p.local,
      p.estado,
      if (p.estaEstancada(ahora)) '⏳ $dias d sin cambios',
      if (p.estaBloqueada && (p.bloqueo?.tieneDependencia ?? false)) 'espera: ${p.bloqueo!.dependeDe}',
    ];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(width: 4, color: colorDePrioridad(p.prioridad)),
          Expanded(
            child: ListTile(
              dense: estado.compacto,
              visualDensity: estado.compacto ? VisualDensity.compact : VisualDensity.standard,
              selected: seleccionado ?? false,
              onTap: onTap,
              onLongPress: onLongPress,
              leading: seleccionado == null
                  ? CircleAvatar(radius: 6, backgroundColor: colorDeGrupo(p.grupo, estado.personal))
                  : Checkbox(value: seleccionado, onChanged: (_) => onTap()),
              title: Text(
                p.tarea,
                style: TextStyle(decoration: p.estaCompletada ? TextDecoration.lineThrough : null),
              ),
              subtitle: Text(
                detalles.join(' · '),
                style: TextStyle(color: vencida ? Theme.of(context).colorScheme.error : null),
              ),
              trailing: p.checklist.isEmpty ? null : Text('${p.pasosHechos}/${p.checklist.length}'),
            ),
          ),
        ],
      ),
    );
  }
}
