import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/panel_notifier.dart';
import 'comunes.dart';

/// "Todos" o una persona: cada chip lleva el avatar de su color.
class FiltroPersonaChips extends StatelessWidget {
  const FiltroPersonaChips({super.key});

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    final esquema = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _chip(
          context,
          avatar: Icon(Icons.groups_2_rounded, size: 18, color: esquema.primary),
          texto: 'Todos',
          elegido: estado.filtro == null,
          alElegir: () => context.read<PanelNotifier>().cambiarFiltro(null),
        ),
        for (final p in estado.personal.personas)
          _chip(
            context,
            avatar: AvatarPersona(nombre: p.nombre, personal: estado.personal, tamano: 20),
            texto: p.nombre,
            elegido: estado.filtro == p.nombre,
            alElegir: () => context.read<PanelNotifier>().cambiarFiltro(p.nombre),
          ),
      ],
    );
  }

  Widget _chip(
    BuildContext context, {
    required Widget avatar,
    required String texto,
    required bool elegido,
    required VoidCallback alElegir,
  }) {
    final esquema = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        avatar: avatar,
        label: Text(texto),
        selected: elegido,
        side: BorderSide(color: elegido ? esquema.primary.withAlpha(140) : esquema.outlineVariant),
        labelStyle: TextStyle(fontWeight: elegido ? FontWeight.w700 : FontWeight.w500),
        onSelected: (_) => alElegir(),
      ),
    );
  }
}
