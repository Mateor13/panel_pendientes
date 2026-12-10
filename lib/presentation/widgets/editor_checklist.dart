import 'package:flutter/material.dart';

import '../../domain/entities/checklist_item.dart';
import '../theme/tema.dart';

/// Lista de pasos con casilla, botones para editar y quitar, y un campo para agregar más
/// (Enter agrega el paso y deja el campo listo para escribir el siguiente).
class EditorChecklist extends StatefulWidget {
  const EditorChecklist({super.key, required this.pasos, required this.alCambiar, this.alAlternar});

  final List<ChecklistItem> pasos;

  /// Se llama con la lista completa cuando se agrega, edita o quita un paso (o se marca, si no hay [alAlternar]).
  final ValueChanged<List<ChecklistItem>> alCambiar;

  /// Para marcar/desmarcar un paso con su propia acción (en el detalle se guarda al instante).
  final ValueChanged<int>? alAlternar;

  @override
  State<EditorChecklist> createState() => _EditorChecklistState();
}

class _EditorChecklistState extends State<EditorChecklist> {
  final _nuevo = TextEditingController();
  final _foco = FocusNode();

  /// Paso que se está editando (null si ninguno) y su texto.
  int? _editando;
  final _edicion = TextEditingController();

  @override
  void dispose() {
    _nuevo.dispose();
    _foco.dispose();
    _edicion.dispose();
    super.dispose();
  }

  void _agregar() {
    final texto = _nuevo.text.trim();
    if (texto.isEmpty) return;
    widget.alCambiar([...widget.pasos, ChecklistItem(texto: texto, hecho: false)]);
    _nuevo.clear();
    _foco.requestFocus();
  }

  void _alternar(int i) {
    if (widget.alAlternar != null) {
      widget.alAlternar!(i);
      return;
    }
    widget.alCambiar([
      for (var j = 0; j < widget.pasos.length; j++)
        j == i ? widget.pasos[j].copyWith(hecho: !widget.pasos[j].hecho) : widget.pasos[j],
    ]);
  }

  void _editar(int i) {
    _terminarEdicion();
    _edicion.text = widget.pasos[i].texto;
    setState(() => _editando = i);
  }

  /// Guarda el paso que se estaba editando (si quedó vacío, se deja como estaba).
  void _terminarEdicion() {
    final i = _editando;
    if (i == null) return;
    setState(() => _editando = null);
    final texto = _edicion.text.trim();
    if (i >= widget.pasos.length || texto.isEmpty || texto == widget.pasos[i].texto) return;
    widget.alCambiar([
      for (var j = 0; j < widget.pasos.length; j++) j == i ? widget.pasos[j].copyWith(texto: texto) : widget.pasos[j],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final estilo = Theme.of(context).textTheme.bodyLarge!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.pasos.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: Row(
              children: [
                Checkbox(
                  value: widget.pasos[i].hecho,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                  onChanged: (_) => _alternar(i),
                ),
                Expanded(
                  child: _editando == i
                      ? TextField(
                          controller: _edicion,
                          autofocus: true,
                          maxLength: 120,
                          style: estilo,
                          decoration: const InputDecoration(isDense: true, counterText: ''),
                          // Con onEditingComplete el campo no pierde el foco solo; lo cierra _terminarEdicion.
                          onEditingComplete: _terminarEdicion,
                          onTapOutside: (_) => _terminarEdicion(),
                        )
                      : InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () => _editar(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: AnimatedDefaultTextStyle(
                              duration: Medidas.duracion,
                              style: estilo.copyWith(
                                decoration: widget.pasos[i].hecho ? TextDecoration.lineThrough : null,
                                color: widget.pasos[i].hecho ? esquema.onSurfaceVariant : esquema.onSurface,
                              ),
                              child: Text(widget.pasos[i].texto),
                            ),
                          ),
                        ),
                ),
                if (_editando == i)
                  IconButton(
                    tooltip: 'Guardar',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.check_rounded, size: 18, color: esquema.primary),
                    onPressed: _terminarEdicion,
                  )
                else
                  IconButton(
                    tooltip: 'Editar paso',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.edit_outlined, size: 17, color: esquema.outline),
                    onPressed: () => _editar(i),
                  ),
                IconButton(
                  tooltip: 'Quitar paso',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.close_rounded, size: 18, color: esquema.outline),
                  onPressed: () {
                    if (_editando != null) setState(() => _editando = null);
                    widget.alCambiar([...widget.pasos]..removeAt(i));
                  },
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: TextField(
            controller: _nuevo,
            focusNode: _foco,
            maxLength: 120,
            textInputAction: TextInputAction.done,
            // onEditingComplete (en vez de onSubmitted) evita que Enter quite el foco: se sigue escribiendo
            // el siguiente paso sin volver a hacer clic.
            onEditingComplete: _agregar,
            decoration: InputDecoration(
              hintText: 'Agregar un paso…',
              isDense: true,
              counterText: '',
              prefixIcon: const Icon(Icons.add_rounded, size: 20),
              suffixIcon: IconButton(
                tooltip: 'Agregar',
                icon: const Icon(Icons.keyboard_return_rounded, size: 18),
                onPressed: _agregar,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Chips para elegir uno o varios locales. Muestra también los que ya tenía el pendiente aunque
/// no estén en la lista del panel, para no perderlos.
class SelectorLocales extends StatelessWidget {
  const SelectorLocales({super.key, required this.opciones, required this.elegidos, required this.alCambiar});

  final List<String> opciones;
  final List<String> elegidos;
  final ValueChanged<List<String>> alCambiar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final todos = [...opciones, ...elegidos.where((e) => !opciones.contains(e))];
    const color = Color(0xFF0D9488);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final l in todos)
          FilterChip(
            avatar: Icon(
              elegidos.contains(l) ? Icons.check_rounded : Icons.place_outlined,
              size: 16,
              color: elegidos.contains(l) ? color : esquema.onSurfaceVariant,
            ),
            label: Text(l),
            selected: elegidos.contains(l),
            selectedColor: color.withAlpha(36),
            side: BorderSide(color: elegidos.contains(l) ? color : esquema.outlineVariant),
            onSelected: (si) => alCambiar([
              // Se conserva el orden de la lista del panel.
              for (final x in todos)
                if (x == l ? si : elegidos.contains(x)) x,
            ]),
          ),
      ],
    );
  }
}
