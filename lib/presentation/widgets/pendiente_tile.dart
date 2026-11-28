import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/fechas.dart';
import '../../domain/entities/pendiente.dart';
import '../state/panel_notifier.dart';
import 'colores.dart';

class PendienteTile extends StatelessWidget {
  const PendienteTile({super.key, required this.pendiente, required this.onTap, this.mostrarFecha = true});

  final Pendiente pendiente;
  final VoidCallback onTap;
  final bool mostrarFecha;

  @override
  Widget build(BuildContext context) {
    final p = pendiente;
    final vencida = p.estaVencida(DateTime.now());
    final detalles = <String>[
      if (mostrarFecha && p.fecha != null) fechaCorta(p.fecha!),
      if (p.hora.isNotEmpty) p.hora,
      if (p.local.isNotEmpty) p.local,
      p.estado,
    ];
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(radius: 6, backgroundColor: colorDeGrupo(p.grupo, context.watch<PanelNotifier>().personal)),
      title: Text(
        p.tarea,
        style: TextStyle(decoration: p.estaCompletada ? TextDecoration.lineThrough : null),
      ),
      subtitle: Text(
        detalles.join(' · '),
        style: TextStyle(color: vencida ? Theme.of(context).colorScheme.error : null),
      ),
      trailing: p.checklist.isEmpty ? null : Text('${p.pasosHechos}/${p.checklist.length}'),
    );
  }
}
