import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/filtro_pendientes.dart';
import '../state/panel_notifier.dart';
import 'filtro_persona_chips.dart';

/// Barra de filtros. Se pone en la agenda y en la lista: las dos leen el mismo
/// estado del [PanelNotifier], así que lo que se cambie en una se ve en la otra.
class BarraFiltros extends StatefulWidget {
  const BarraFiltros({super.key, this.ocultarEstado = false});

  /// En el tablero cada columna es un estado, así que ese filtro no aplica.
  final bool ocultarEstado;

  @override
  State<BarraFiltros> createState() => _BarraFiltrosState();
}

class _BarraFiltrosState extends State<BarraFiltros> {
  final _texto = TextEditingController();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    final c = estado.criterios;
    // Si el texto cambió desde la otra barra, se refleja aquí sin mover el cursor.
    if (_texto.text != c.texto) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _texto.text == c.texto) return;
        _texto.value = TextEditingValue(text: c.texto, selection: TextSelection.collapsed(offset: c.texto.length));
      });
    }
    final op = estado.panel?.configuracion.opciones;
    void poner(FiltroPendientes f) => context.read<PanelNotifier>().cambiarCriterios(f);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _texto,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Buscar',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (v) => poner(c.copyWith(texto: v)),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                const FiltroPersonaChips(),
                const SizedBox(width: 8),
                if (!widget.ocultarEstado)
                  _Multi<String>(
                    titulo: 'Estado',
                    opciones: {
                      FiltroPendientes.abiertas: 'Abiertas',
                      for (final e in op?.estados ?? const <String>[]) e: e,
                      FiltroPendientes.sinEstado: 'Sin estado',
                    },
                    elegidos: c.estados,
                    alCambiar: (v) => poner(c.copyWith(estados: v)),
                  ),
                _Multi<String>(
                  titulo: 'Prioridad',
                  opciones: {for (final x in op?.prioridades ?? const <String>[]) x: x},
                  elegidos: c.prioridades,
                  alCambiar: (v) => poner(c.copyWith(prioridades: v)),
                ),
                _Multi<String>(
                  titulo: 'Local',
                  opciones: {for (final x in estado.localesDisponibles) x: x},
                  elegidos: c.locales,
                  alCambiar: (v) => poner(c.copyWith(locales: v)),
                ),
                _Multi<FiltroFecha>(
                  titulo: 'Fecha',
                  opciones: {for (final f in FiltroFecha.values) f: f.etiqueta},
                  elegidos: c.fechas,
                  alCambiar: (v) => poner(c.copyWith(fechas: v)),
                ),
                _Multi<String>(
                  titulo: 'Etiqueta',
                  opciones: {for (final x in estado.etiquetasDisponibles) x: x},
                  elegidos: c.etiquetas,
                  alCambiar: (v) => poner(c.copyWith(etiquetas: v)),
                ),
                if (c.activo)
                  TextButton(onPressed: context.read<PanelNotifier>().limpiarCriterios, child: const Text('Limpiar')),
              ],
            ),
          ),
          if (c.fechas.contains(FiltroFecha.rango))
            Row(
              children: [
                _BotonFecha(
                  etiqueta: 'Desde',
                  fecha: c.desde,
                  alElegir: (d) => poner(c.copyWith(desde: d)),
                  alQuitar: () => poner(c.copyWith(quitarDesde: true)),
                ),
                const SizedBox(width: 8),
                _BotonFecha(
                  etiqueta: 'Hasta',
                  fecha: c.hasta,
                  alElegir: (d) => poner(c.copyWith(hasta: d)),
                  alQuitar: () => poner(c.copyWith(quitarHasta: true)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Selector de varias opciones en una hoja inferior.
class _Multi<T> extends StatelessWidget {
  const _Multi({required this.titulo, required this.opciones, required this.elegidos, required this.alCambiar});

  final String titulo;
  final Map<T, String> opciones;
  final Set<T> elegidos;
  final ValueChanged<Set<T>> alCambiar;

  @override
  Widget build(BuildContext context) {
    final etiqueta = elegidos.isEmpty
        ? titulo
        : elegidos.length == 1
            ? opciones[elegidos.first] ?? titulo
            : '$titulo (${elegidos.length})';
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        avatar: elegidos.isEmpty ? null : const Icon(Icons.check, size: 16),
        label: Text(etiqueta),
        onPressed: opciones.isEmpty ? null : () => _abrir(context),
      ),
    );
  }

  Future<void> _abrir(BuildContext context) async {
    var actual = {...elegidos};
    await showModalBottomSheet<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(padding: const EdgeInsets.all(16), child: Text(titulo, style: Theme.of(context).textTheme.titleMedium)),
              for (final e in opciones.entries)
                CheckboxListTile(
                  title: Text(e.value),
                  value: actual.contains(e.key),
                  onChanged: (v) {
                    setState(() => v == true ? actual.add(e.key) : actual.remove(e.key));
                    alCambiar({...actual});
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BotonFecha extends StatelessWidget {
  const _BotonFecha({required this.etiqueta, required this.fecha, required this.alElegir, required this.alQuitar});

  final String etiqueta;
  final DateTime? fecha;
  final ValueChanged<DateTime> alElegir;
  final VoidCallback alQuitar;

  @override
  Widget build(BuildContext context) {
    final f = fecha;
    return InputChip(
      label: Text(f == null ? etiqueta : '$etiqueta: ${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}'),
      onDeleted: f == null ? null : alQuitar,
      onPressed: () async {
        final d = await showDatePicker(
          context: context,
          initialDate: f ?? DateTime.now(),
          firstDate: DateTime(2024),
          lastDate: DateTime(2030),
        );
        if (d != null) alElegir(DateTime(d.year, d.month, d.day));
      },
    );
  }
}
