import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/panel_notifier.dart';

class FiltroPersonaChips extends StatelessWidget {
  const FiltroPersonaChips({super.key});

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _chip(const Text('Todos'), estado.filtro == null, () => context.read<PanelNotifier>().cambiarFiltro(null)),
        for (final p in estado.personal.personas)
          _chip(Text(p.nombre), estado.filtro == p.nombre, () => context.read<PanelNotifier>().cambiarFiltro(p.nombre)),
      ],
    );
  }

  Widget _chip(Widget label, bool elegido, VoidCallback alElegir) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(label: label, selected: elegido, onSelected: (_) => alElegir()),
      );
}
