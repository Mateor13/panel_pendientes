import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/pendiente.dart';
import '../state/panel_notifier.dart';
import '../widgets/barra_filtros.dart';
import '../widgets/pendiente_tile.dart';
import 'detalle_page.dart';

/// Todos los pendientes. Usa los mismos filtros que la agenda.
class ListaPage extends StatelessWidget {
  const ListaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    final lista = estado.filtrados()..sort(_porFecha);
    return Column(
      children: [
        const BarraFiltros(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text('${lista.length} ${lista.length == 1 ? 'pendiente' : 'pendientes'}',
                style: Theme.of(context).textTheme.bodySmall),
          ),
        ),
        Expanded(
          child: lista.isEmpty
              ? const Center(child: Text('Sin resultados'))
              : ListView.builder(
                  itemCount: lista.length,
                  itemBuilder: (_, i) => PendienteTile(
                    pendiente: lista[i],
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => DetallePage(tarea: lista[i].tarea))),
                  ),
                ),
        ),
      ],
    );
  }

  /// Con fecha primero (la más cercana arriba); sin fecha al final.
  static int _porFecha(Pendiente a, Pendiente b) {
    if (a.fecha == null && b.fecha == null) return a.tarea.compareTo(b.tarea);
    if (a.fecha == null) return 1;
    if (b.fecha == null) return -1;
    return a.fecha!.compareTo(b.fecha!);
  }
}
