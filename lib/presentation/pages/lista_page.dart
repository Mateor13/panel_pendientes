import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/pendiente.dart';
import '../../domain/usecases/agrupar_pendientes.dart';
import '../state/panel_notifier.dart';
import '../widgets/barra_filtros.dart';
import '../widgets/hoja_lote.dart';
import '../widgets/pendiente_tile.dart';
import 'detalle_page.dart';

/// Todos los pendientes. Usa los mismos filtros que la agenda; se puede agrupar y seleccionar varios.
class ListaPage extends StatefulWidget {
  const ListaPage({super.key});

  @override
  State<ListaPage> createState() => _ListaPageState();
}

class _ListaPageState extends State<ListaPage> {
  final Set<String> _plegados = {};

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    final ahora = DateTime.now();
    final lista = estado.filtrados()..sort(_porFecha);
    final grupos = agruparPendientes(
      lista,
      estado.agruparPor,
      ahora,
      estados: estado.panel?.configuracion.opciones.estados ?? const [],
      personal: estado.personal,
    );
    final seleccionando = estado.seleccion.isNotEmpty;
    return Column(
      children: [
        const BarraFiltros(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              if (seleccionando) ...[
                TextButton(onPressed: () => estado.seleccionarTodos(lista), child: const Text('Todos')),
                TextButton(onPressed: estado.limpiarSeleccion, child: const Text('Cancelar')),
                Text('${estado.seleccion.length} seleccionados'),
              ] else ...[
                const Text('Agrupar: '),
                DropdownButton<AgruparPor>(
                  value: estado.agruparPor,
                  underline: const SizedBox.shrink(),
                  items: [for (final m in AgruparPor.values) DropdownMenuItem(value: m, child: Text(m.etiqueta))],
                  onChanged: (m) {
                    if (m != null) context.read<PanelNotifier>().cambiarAgrupar(m);
                  },
                ),
              ],
              const Spacer(),
              Text('${lista.length} ${lista.length == 1 ? 'pendiente' : 'pendientes'}',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        Expanded(
          child: lista.isEmpty
              ? const Center(child: Text('Sin resultados'))
              : ListView(
                  padding: const EdgeInsets.only(bottom: 88),
                  children: [
                    for (final g in grupos.entries) ...[
                      if (g.key.isNotEmpty) _CabeceraGrupo(
                        nombre: g.key,
                        cantidad: g.value.length,
                        plegado: _plegados.contains(g.key),
                        alTocar: () => setState(() => _plegados.contains(g.key) ? _plegados.remove(g.key) : _plegados.add(g.key)),
                      ),
                      if (!_plegados.contains(g.key))
                        for (final p in g.value) _fila(context, estado, p),
                    ],
                  ],
                ),
        ),
        if (seleccionando)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: FilledButton.icon(
                icon: const Icon(Icons.edit),
                label: Text('Cambiar ${estado.seleccion.length}…'),
                onPressed: () => mostrarHojaLote(context),
              ),
            ),
          ),
      ],
    );
  }

  Widget _fila(BuildContext context, PanelNotifier estado, Pendiente p) {
    final seleccionando = estado.seleccion.isNotEmpty;
    return PendienteTile(
      pendiente: p,
      seleccionado: seleccionando ? estado.seleccion.contains(p.tarea) : null,
      onLongPress: () => context.read<PanelNotifier>().alternarSeleccion(p.tarea),
      onTap: () {
        if (seleccionando) {
          context.read<PanelNotifier>().alternarSeleccion(p.tarea);
        } else {
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DetallePage(tarea: p.tarea)));
        }
      },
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

class _CabeceraGrupo extends StatelessWidget {
  const _CabeceraGrupo({required this.nombre, required this.cantidad, required this.plegado, required this.alTocar});

  final String nombre;
  final int cantidad;
  final bool plegado;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: alTocar,
        child: Container(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Icon(plegado ? Icons.chevron_right : Icons.expand_more, size: 20),
              const SizedBox(width: 4),
              Text(nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(width: 8),
              Text('$cantidad'),
            ],
          ),
        ),
      );
}
