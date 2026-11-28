import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/pendiente.dart';
import '../state/panel_notifier.dart';
import '../widgets/colores.dart';
import '../widgets/filtro_persona_chips.dart';
import 'detalle_page.dart';

/// Tablero por estado: mantén pulsada una tarjeta y suéltala en otra columna.
class TableroPage extends StatelessWidget {
  const TableroPage({super.key});

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    final estados = estado.panel?.configuracion.opciones.estados ?? const <String>[];
    final visibles = estado.visibles;
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Align(alignment: Alignment.centerLeft, child: FiltroPersonaChips()),
        ),
        Expanded(
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(8),
            children: [
              for (final e in estados)
                _Columna(
                  estado: e,
                  pendientes: visibles.where((p) => p.estado == e).toList(),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Columna extends StatelessWidget {
  const _Columna({required this.estado, required this.pendientes});

  final String estado;
  final List<Pendiente> pendientes;

  @override
  Widget build(BuildContext context) {
    return DragTarget<Pendiente>(
      onWillAcceptWithDetails: (d) => d.data.estado != estado,
      onAcceptWithDetails: (d) => context.read<PanelNotifier>().cambiarEstado(d.data, estado),
      builder: (context, candidatos, _) => Container(
        width: 260,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: candidatos.isNotEmpty
              ? Theme.of(context).colorScheme.primaryContainer
              : Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$estado · ${pendientes.length}', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: [for (final p in pendientes) _Tarjeta(pendiente: p)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.pendiente});

  final Pendiente pendiente;

  @override
  Widget build(BuildContext context) {
    final tarjeta = Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => DetallePage(tarea: pendiente.tarea))),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              CircleAvatar(radius: 5, backgroundColor: colorDeGrupo(pendiente.grupo, context.watch<PanelNotifier>().personal)),
              const SizedBox(width: 8),
              Expanded(child: Text(pendiente.tarea)),
            ],
          ),
        ),
      ),
    );
    return LongPressDraggable<Pendiente>(
      data: pendiente,
      feedback: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(width: 240, child: tarjeta),
      ),
      childWhenDragging: Opacity(opacity: 0.4, child: tarjeta),
      child: tarjeta,
    );
  }
}
