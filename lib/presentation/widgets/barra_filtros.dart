import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/filtro_pendientes.dart';
import '../state/panel_notifier.dart';
import '../theme/tema.dart';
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
      padding: EdgeInsets.fromLTRB(esAmplio(context) ? 28 : 12, 4, esAmplio(context) ? 28 : 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _texto,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              hintText: 'Buscar pendientes…',
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 1.6),
              ),
              suffixIcon: c.texto.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      tooltip: 'Borrar búsqueda',
                      onPressed: () => poner(c.copyWith(texto: '')),
                    ),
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
                    icono: Icons.radio_button_checked_rounded,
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
                  icono: Icons.flag_outlined,
                  opciones: {for (final x in op?.prioridades ?? const <String>[]) x: x},
                  elegidos: c.prioridades,
                  alCambiar: (v) => poner(c.copyWith(prioridades: v)),
                ),
                _Multi<String>(
                  titulo: 'Local',
                  icono: Icons.place_outlined,
                  opciones: {for (final x in estado.localesDisponibles) x: x},
                  elegidos: c.locales,
                  alCambiar: (v) => poner(c.copyWith(locales: v)),
                ),
                _Multi<FiltroFecha>(
                  titulo: 'Fecha',
                  icono: Icons.event_outlined,
                  opciones: {for (final f in FiltroFecha.values) f: f.etiqueta},
                  elegidos: c.fechas,
                  alCambiar: (v) => poner(c.copyWith(fechas: v)),
                ),
                _Multi<String>(
                  titulo: 'Etiqueta',
                  icono: Icons.sell_outlined,
                  opciones: {for (final x in estado.etiquetasDisponibles) x: x},
                  elegidos: c.etiquetas,
                  alCambiar: (v) => poner(c.copyWith(etiquetas: v)),
                ),
                if (c.activo)
                  TextButton.icon(
                    onPressed: context.read<PanelNotifier>().limpiarCriterios,
                    icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                    label: const Text('Limpiar'),
                  ),
              ],
            ),
          ),
          if (c.fechas.contains(FiltroFecha.rango))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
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
            ),
        ],
      ),
    );
  }
}

/// Selector de varias opciones en una hoja inferior.
class _Multi<T> extends StatelessWidget {
  const _Multi({
    required this.titulo,
    required this.icono,
    required this.opciones,
    required this.elegidos,
    required this.alCambiar,
  });

  final String titulo;
  final IconData icono;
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
    final esquema = Theme.of(context).colorScheme;
    final activo = elegidos.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        selected: activo,
        avatar: Icon(icono, size: 16, color: activo ? esquema.primary : esquema.onSurfaceVariant),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(etiqueta),
            const SizedBox(width: 2),
            Icon(Icons.expand_more_rounded, size: 16, color: esquema.onSurfaceVariant),
          ],
        ),
        side: BorderSide(color: activo ? esquema.primary.withAlpha(120) : esquema.outlineVariant),
        onSelected: opciones.isEmpty ? null : (_) => _abrir(context),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Row(
                  children: [
                    Icon(icono, size: 20),
                    const SizedBox(width: 8),
                    Text(titulo, style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
              ),
              for (final e in opciones.entries)
                CheckboxListTile(
                  controlAffinity: ListTileControlAffinity.leading,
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
      label: Text(f == null
          ? etiqueta
          : '$etiqueta: ${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}'),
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
