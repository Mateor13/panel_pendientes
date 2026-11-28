import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/pendiente.dart';
import '../state/panel_notifier.dart';
import '../widgets/filtro_persona_chips.dart';
import '../widgets/pendiente_tile.dart';
import 'detalle_page.dart';

class ListaPage extends StatefulWidget {
  const ListaPage({super.key});

  @override
  State<ListaPage> createState() => _ListaPageState();
}

class _ListaPageState extends State<ListaPage> {
  String _busqueda = '';
  bool _soloAbiertos = true;

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    final texto = _busqueda.toLowerCase();
    final lista = estado.visibles.where((p) {
      if (_soloAbiertos && !p.estaAbierta) return false;
      return texto.isEmpty || p.tarea.toLowerCase().contains(texto) || p.local.toLowerCase().contains(texto);
    }).toList()
      ..sort(_porFecha);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Buscar',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _busqueda = v),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Expanded(child: Align(alignment: Alignment.centerLeft, child: FiltroPersonaChips())),
                  FilterChip(
                    label: const Text('Solo abiertos'),
                    selected: _soloAbiertos,
                    onSelected: (v) => setState(() => _soloAbiertos = v),
                  ),
                ],
              ),
            ],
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
