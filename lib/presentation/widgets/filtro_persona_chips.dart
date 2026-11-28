import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/panel_notifier.dart';

class FiltroPersonaChips extends StatelessWidget {
  const FiltroPersonaChips({super.key});

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    return Wrap(
      spacing: 8,
      children: [
        ChoiceChip(
          label: const Text('Todos'),
          selected: estado.filtro == null,
          onSelected: (_) => context.read<PanelNotifier>().cambiarFiltro(null),
        ),
        for (final p in estado.personal.personas)
          ChoiceChip(
            label: Text(p.nombre),
            selected: estado.filtro == p.nombre,
            onSelected: (_) => context.read<PanelNotifier>().cambiarFiltro(p.nombre),
          ),
      ],
    );
  }
}
