import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/configuracion.dart';
import '../state/panel_notifier.dart';
import '../theme/tema.dart';
import 'colores.dart';

enum _Tipo { estados, prioridades, locales }

/// Estados, prioridades y locales del panel. Los que vienen con la hoja son fijos; los agregados aquí
/// se pueden quitar (los pendientes que ya los usan los conservan).
class EditorOpciones extends StatefulWidget {
  const EditorOpciones({super.key});

  @override
  State<EditorOpciones> createState() => _EditorOpcionesState();
}

class _EditorOpcionesState extends State<EditorOpciones> {
  final _controles = {for (final t in _Tipo.values) t: TextEditingController()};
  bool _guardando = false;
  String _mensaje = '';

  @override
  void dispose() {
    for (final c in _controles.values) {
      c.dispose();
    }
    super.dispose();
  }

  static List<String> _de(OpcionesHoja o, _Tipo t) => switch (t) {
        _Tipo.estados => o.estados,
        _Tipo.prioridades => o.prioridades,
        _Tipo.locales => o.locales,
      };

  static OpcionesHoja _con(OpcionesHoja o, _Tipo t, List<String> v) => switch (t) {
        _Tipo.estados => o.copyWith(estados: v),
        _Tipo.prioridades => o.copyWith(prioridades: v),
        _Tipo.locales => o.copyWith(locales: v),
      };

  Future<void> _guardar(OpcionesHoja nuevas, String listo) async {
    setState(() {
      _guardando = true;
      _mensaje = 'Guardando…';
    });
    final error = await context.read<PanelNotifier>().guardarOpciones(nuevas);
    if (!mounted) return;
    setState(() {
      _guardando = false;
      _mensaje = error ?? listo;
    });
  }

  Future<void> _agregar(_Tipo t) async {
    final notifier = context.read<PanelNotifier>();
    final texto = _controles[t]!.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (texto.isEmpty) return;
    if (texto.contains(',') || RegExp(r'^[=+\-@]').hasMatch(texto)) {
      setState(() => _mensaje = 'No puede llevar comas ni empezar con = + - @.');
      return;
    }
    final todas = _de(notifier.panel?.configuracion.opciones ?? OpcionesHoja.vacias, t);
    if (todas.any((x) => x.toLowerCase() == texto.toLowerCase())) {
      setState(() => _mensaje = '«$texto» ya existe.');
      return;
    }
    final extras = notifier.opcionesExtra;
    _controles[t]!.clear();
    await _guardar(_con(extras, t, [..._de(extras, t), texto]), 'Se agregó «$texto».');
  }

  Future<void> _quitar(_Tipo t, String valor) async {
    final extras = context.read<PanelNotifier>().opcionesExtra;
    await _guardar(
      _con(extras, t, _de(extras, t).where((x) => x != valor).toList()),
      'Se quitó «$valor». Los pendientes que lo usaban lo conservan.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<PanelNotifier>();
    final todas = notifier.panel?.configuracion.opciones ?? OpcionesHoja.vacias;
    final extras = notifier.opcionesExtra;
    final esquema = Theme.of(context).colorScheme;

    Widget seccion(_Tipo t, String titulo, String pista, IconData icono, Color Function(String) color) {
      final propias = _de(extras, t);
      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(titulo, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final v in _de(todas, t))
                  propias.contains(v)
                      ? InputChip(
                          avatar: Icon(icono, size: 16, color: color(v)),
                          label: Text(v),
                          tooltip: 'Agregada desde Ajustes',
                          onDeleted: _guardando ? null : () => _quitar(t, v),
                          deleteButtonTooltipMessage: 'Quitar',
                        )
                      : Chip(
                          avatar: Icon(icono, size: 16, color: color(v)),
                          label: Text(v),
                          backgroundColor: esquema.surfaceContainer,
                        ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _controles[t],
              maxLength: 30,
              enabled: !_guardando,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _agregar(t),
              decoration: InputDecoration(
                hintText: pista,
                isDense: true,
                counterText: '',
                prefixIcon: const Icon(Icons.add_rounded, size: 20),
                suffixIcon: IconButton(
                  tooltip: 'Agregar',
                  icon: const Icon(Icons.keyboard_return_rounded, size: 18),
                  onPressed: _guardando ? null : () => _agregar(t),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        seccion(_Tipo.estados, 'Estados', 'Nuevo estado (ej.: En revisión)', Icons.circle, colorDeEstado),
        seccion(_Tipo.prioridades, 'Prioridades', 'Nueva prioridad (ej.: Urgente)', Icons.flag_rounded, (v) {
          final c = colorDePrioridad(v);
          return c == Colors.transparent ? const Color(0xFF94A3B8) : c;
        }),
        seccion(_Tipo.locales, 'Locales', 'Nuevo local (ej.: EVE6 (COSTA))', Icons.place_outlined,
            (_) => const Color(0xFF0D9488)),
        Text(
          'Las que tienen × las agregaste aquí y se pueden quitar. Las demás vienen con la hoja de cálculo.',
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
