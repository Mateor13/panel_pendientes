import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/panel_notifier.dart';

class FiltroPersonaChips extends StatelessWidget {
  const FiltroPersonaChips({super.key});

  static const _etiquetas = {
    FiltroPersona.ambos: 'Ambos',
    FiltroPersona.mateo: 'Mateo',
    FiltroPersona.joss: 'Joss',
  };

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    return Wrap(
      spacing: 8,
      children: [
        for (final f in FiltroPersona.values)
          ChoiceChip(
            label: Text(_etiquetas[f]!),
            selected: estado.filtro == f,
            onSelected: (_) => context.read<PanelNotifier>().cambiarFiltro(f),
          ),
      ],
    );
  }
}
