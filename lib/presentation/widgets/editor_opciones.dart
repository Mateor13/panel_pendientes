import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/configuracion.dart';
import '../pages/detalle_page.dart' show pedirTexto;
import '../state/panel_notifier.dart';
import '../theme/tema.dart';
import 'colores.dart';

/// Estados, prioridades y locales del panel: agregar, renombrar, ordenar (arrastrando) y quitar.
/// Cada cambio se guarda enseguida y vale para todo el equipo. Renombrar cambia también los pendientes
/// que usan esa opción; quitarla no los toca (la conservan).
class EditorOpciones extends StatefulWidget {
  const EditorOpciones({super.key});

  @override
  State<EditorOpciones> createState() => _EditorOpcionesState();
}

class _EditorOpcionesState extends State<EditorOpciones> {
  final _nuevas = {for (final t in TipoOpcion.values) t: TextEditingController()};
  bool _guardando = false;
  String _mensaje = '';

  static const _titulos = {
    TipoOpcion.estados: 'Estados',
    TipoOpcion.prioridades: 'Prioridades',
    TipoOpcion.locales: 'Locales',
  };
  static const _pistas = {
    TipoOpcion.estados: 'Nuevo estado (ej.: En revisión)',
    TipoOpcion.prioridades: 'Nueva prioridad (ej.: Urgente)',
    TipoOpcion.locales: 'Nuevo local (ej.: EVE6 (COSTA))',
  };

  @override
  void dispose() {
    for (final c in _nuevas.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// null si el nombre sirve; si no, por qué. [actual] es el nombre que se está cambiando (puede repetirse).
  String? _problema(TipoOpcion tipo, String nombre, {String? actual}) {
    if (nombre.isEmpty) return 'Escribe un nombre.';
    if (nombre.contains(',') || RegExp(r'^[=+\-@]').hasMatch(nombre)) {
      return 'No puede llevar comas ni empezar con = + - @.';
    }
    final lista = context.read<PanelNotifier>().listas.de(tipo);
    final repetido = lista.any((x) => x.toLowerCase() == nombre.toLowerCase() && x != actual);
    return repetido ? '«$nombre» ya existe.' : null;
  }

  Future<void> _guardar(OpcionesHoja nuevas, String listo, {List<Renombre> renombres = const []}) async {
    setState(() {
      _guardando = true;
      _mensaje = 'Guardando…';
    });
    final mensajero = ScaffoldMessenger.maybeOf(context);
    final error = await context.read<PanelNotifier>().guardarListas(nuevas, renombres: renombres);
    if (!mounted) return;
    setState(() {
      _guardando = false;
      _mensaje = error ?? listo;
    });
    // El mensaje de abajo puede quedar fuera de la pantalla: los errores también se avisan aquí.
    if (error != null) {
      mensajero?.showSnackBar(SnackBar(content: Text(error), duration: const Duration(seconds: 8)));
    }
  }

  Future<void> _agregar(TipoOpcion tipo) async {
    final nombre = _nuevas[tipo]!.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    final problema = _problema(tipo, nombre);
    if (problema != null) {
      setState(() => _mensaje = problema);
      return;
    }
    final listas = context.read<PanelNotifier>().listas;
    _nuevas[tipo]!.clear();
    await _guardar(listas.con(tipo, [...listas.de(tipo), nombre]), 'Se agregó «$nombre».');
  }

  Future<void> _renombrar(TipoOpcion tipo, String actual) async {
    final notifier = context.read<PanelNotifier>();
    final usos = notifier.usosDe(tipo, actual);
    final texto = await pedirTexto(
      context,
      titulo: usos == 0
          ? 'Cambiar nombre'
          : 'Cambiar nombre (se cambia en $usos ${usos == 1 ? 'pendiente' : 'pendientes'})',
      inicial: actual,
      maxLength: 30,
    );
    if (texto == null || !mounted) return;
    final nombre = texto.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (nombre == actual) return;
    final problema = _problema(tipo, nombre, actual: actual);
    if (problema != null) {
      setState(() => _mensaje = problema);
      return;
    }
    final listas = notifier.listas;
    await _guardar(
      listas.con(tipo, [for (final x in listas.de(tipo)) x == actual ? nombre : x]),
      usos == 0 ? 'Ahora se llama «$nombre».' : 'Ahora se llama «$nombre», también en sus pendientes.',
      renombres: [Renombre(tipo, actual, nombre)],
    );
  }

  Future<void> _quitar(TipoOpcion tipo, String valor) async {
    final notifier = context.read<PanelNotifier>();
    final usos = notifier.usosDe(tipo, valor);
    final seguro = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿Quitar «$valor»?'),
        content: Text(usos == 0
            ? 'Ya no se podrá elegir.'
            : 'Ya no se podrá elegir. ${usos == 1 ? 'El pendiente que lo usa lo conserva' : 'Los $usos pendientes que lo usan lo conservan'} '
                'hasta que se les cambie.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Quitar')),
        ],
      ),
    );
    if (seguro != true || !mounted) return;
    final listas = notifier.listas;
    await _guardar(listas.con(tipo, listas.de(tipo).where((x) => x != valor).toList()), 'Se quitó «$valor».');
  }

  Future<void> _ordenar(TipoOpcion tipo, int desde, int hasta) async {
    final listas = context.read<PanelNotifier>().listas;
    final lista = [...listas.de(tipo)];
    final x = lista.removeAt(desde);
    lista.insert(hasta, x); // onReorderItem ya ajusta el índice de destino
    await _guardar(listas.con(tipo, lista), 'Orden guardado.');
  }

  static Color _color(TipoOpcion tipo, String v) => switch (tipo) {
        TipoOpcion.estados => colorDeEstado(v),
        TipoOpcion.prioridades =>
          colorDePrioridad(v) == Colors.transparent ? const Color(0xFF94A3B8) : colorDePrioridad(v),
        TipoOpcion.locales => const Color(0xFF0D9488),
      };

  static IconData _icono(TipoOpcion tipo) => switch (tipo) {
        TipoOpcion.estados => Icons.circle,
        TipoOpcion.prioridades => Icons.flag_rounded,
        TipoOpcion.locales => Icons.place_outlined,
      };

  Widget _seccion(BuildContext context, TipoOpcion tipo) {
    final notifier = context.watch<PanelNotifier>();
    final lista = notifier.listas.de(tipo);
    final esquema = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${_titulos[tipo]} (${lista.length})', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: lista.length,
            onReorderItem: (a, b) => _guardando ? null : _ordenar(tipo, a, b),
            itemBuilder: (context, i) {
              final v = lista[i];
              final fija = notifier.esProtegida(tipo, v);
              final usos = notifier.usosDe(tipo, v);
              return Material(
                key: ValueKey('${tipo.name}-$v'),
                color: Colors.transparent,
                child: Row(
                  children: [
                    ReorderableDragStartListener(
                      index: i,
                      enabled: !_guardando,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Icon(Icons.drag_indicator_rounded,
                            size: 20, color: esquema.outline, semanticLabel: 'Arrastrar para ordenar'),
                      ),
                    ),
                    Icon(_icono(tipo), size: 14, color: _color(tipo, v)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(v, overflow: TextOverflow.ellipsis)),
                    if (usos > 0) Text('$usos', style: TextStyle(color: esquema.onSurfaceVariant, fontSize: 12.5)),
                    if (fija)
                      Tooltip(
                        message: 'El panel usa este estado: no se puede renombrar ni quitar.',
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Icon(Icons.lock_outline_rounded, size: 18, color: esquema.outline),
                        ),
                      )
                    else ...[
                      IconButton(
                        tooltip: 'Cambiar nombre',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: _guardando ? null : () => _renombrar(tipo, v),
                      ),
                      IconButton(
                        tooltip: 'Quitar',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        onPressed: _guardando || lista.length <= 1 ? null : () => _quitar(tipo, v),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _nuevas[tipo],
            maxLength: 30,
            enabled: !_guardando,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _agregar(tipo),
            decoration: InputDecoration(
              hintText: _pistas[tipo],
              isDense: true,
              counterText: '',
              prefixIcon: const Icon(Icons.add_rounded, size: 20),
              suffixIcon: IconButton(
                tooltip: 'Agregar',
                icon: const Icon(Icons.keyboard_return_rounded, size: 18),
                onPressed: _guardando ? null : () => _agregar(tipo),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final t in TipoOpcion.values) _seccion(context, t),
        Text(
          'Arrastra ⠿ para cambiar el orden (así aparecen al elegir). El número es cuántos pendientes la usan. '
          'Cambiar el nombre lo cambia también en esos pendientes; quitar una opción no los toca.',
          style: TextStyle(color: esquema.onSurfaceVariant, fontSize: 12.5),
        ),
        AnimatedSize(
          duration: Medidas.duracion,
          child: _mensaje.isEmpty
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_mensaje, style: TextStyle(color: esquema.onSurfaceVariant)),
                ),
        ),
      ],
    );
  }
}
