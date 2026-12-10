import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/recordatorio.dart';
import '../state/recordatorios_notifier.dart';

/// Ajuste de los recordatorios: activarlos y elegir con cuánta antelación avisan.
class EditorRecordatorios extends StatefulWidget {
  const EditorRecordatorios({super.key});

  @override
  State<EditorRecordatorios> createState() => _EditorRecordatoriosState();
}

class _EditorRecordatoriosState extends State<EditorRecordatorios> {
  String? _error;

  Future<void> _cambiar(AjusteRecordatorio nuevo) async {
    final error = await context.read<RecordatoriosNotifier>().cambiar(nuevo);
    if (mounted) setState(() => _error = error);
  }

  Future<void> _personalizar(AjusteRecordatorio actual) async {
    final elegida = await showDialog<Duration>(
      context: context,
      builder: (_) => _DialogoPersonalizado(inicial: actual.antelacion),
    );
    if (elegida != null) await _cambiar(actual.copyWith(antelacion: elegida));
  }

  @override
  Widget build(BuildContext context) {
    final r = context.watch<RecordatoriosNotifier>();
    final a = r.ajuste;
    final esquema = Theme.of(context).colorScheme;
    final textos = Theme.of(context).textTheme;

    if (!r.disponible) {
      return Text(
        'Los recordatorios llegan como notificación en la app de Android. Instálala en tu teléfono y actívalos ahí.',
        style: textos.bodyMedium?.copyWith(color: esquema.onSurfaceVariant),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Avisarme de mis pendientes'),
          subtitle: const Text('Los que tienen fecha y te tienen como responsable. Un pendiente con '
              'recordatorio propio avisa a su hora aunque esto esté apagado.'),
          value: a.activo,
          onChanged: (v) => _cambiar(a.copyWith(activo: v)),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          child: !a.activo
              ? const SizedBox(width: double.infinity)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    Text('¿Cuándo?', style: textos.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final d in AjusteRecordatorio.opciones)
                          ChoiceChip(
                            label: Text(describirAntelacion(d)),
                            selected: a.antelacion == d,
                            onSelected: (_) => _cambiar(a.copyWith(antelacion: d)),
                          ),
                        ChoiceChip(
                          avatar: const Icon(Icons.tune_rounded, size: 18),
                          label: Text(a.esPersonalizado
                              ? 'Personalizado: ${describirAntelacion(a.antelacion)}'
                              : 'Personalizado'),
                          selected: a.esPersonalizado,
                          onSelected: (_) => _personalizar(a),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Si un pendiente no tiene hora, se toma como a las $horaSinHora:00. '
                      '${r.programados == 1 ? 'Hay 1 aviso programado.' : 'Hay ${r.programados} avisos programados.'}',
                      style: textos.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
                    ),
                  ],
                ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(_error!, style: TextStyle(color: esquema.error)),
          ),
      ],
    );
  }
}

enum _Unidad { minutos, horas, dias }

/// Antelación a medida: un número y si son minutos, horas o días.
class _DialogoPersonalizado extends StatefulWidget {
  const _DialogoPersonalizado({required this.inicial});

  final Duration inicial;

  @override
  State<_DialogoPersonalizado> createState() => _DialogoPersonalizadoState();
}

class _DialogoPersonalizadoState extends State<_DialogoPersonalizado> {
  late _Unidad _unidad;
  late final TextEditingController _numero;

  @override
  void initState() {
    super.initState();
    final m = widget.inicial.inMinutes;
    final (unidad, n) = m % (60 * 24) == 0
        ? (_Unidad.dias, m ~/ (60 * 24))
        : (m % 60 == 0 ? (_Unidad.horas, m ~/ 60) : (_Unidad.minutos, m));
    _unidad = unidad;
    _numero = TextEditingController(text: '$n');
  }

  @override
  void dispose() {
    _numero.dispose();
    super.dispose();
  }

  Duration? get _duracion {
    final n = int.tryParse(_numero.text.trim());
    if (n == null || n <= 0) return null;
    final d = switch (_unidad) {
      _Unidad.minutos => Duration(minutes: n),
      _Unidad.horas => Duration(hours: n),
      _Unidad.dias => Duration(days: n),
    };
    return d > AjusteRecordatorio.maxima ? null : d;
  }

  @override
  Widget build(BuildContext context) {
    final d = _duracion;
    return AlertDialog(
      title: const Text('Recordatorio personalizado'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _numero,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
            decoration: InputDecoration(
              labelText: 'Cuánto antes',
              errorText: d == null ? 'Entre 1 minuto y ${AjusteRecordatorio.maxima.inDays} días' : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          SegmentedButton<_Unidad>(
            segments: const [
              ButtonSegment(value: _Unidad.minutos, label: Text('Minutos')),
              ButtonSegment(value: _Unidad.horas, label: Text('Horas')),
              ButtonSegment(value: _Unidad.dias, label: Text('Días')),
            ],
            selected: {_unidad},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _unidad = s.first),
          ),
          if (d != null) ...[
            const SizedBox(height: 12),
            Text('Te avisará ${describirAntelacion(d)}.'),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: d == null ? null : () => Navigator.pop(context, d), child: const Text('Guardar')),
      ],
    );
  }
}

/// Recordatorios de un pendiente: varias antelaciones a la vez (48 h, 24 h, 30 min…) y las personalizadas
/// que se quieran («Personalizado» se puede usar varias veces).
class SelectorAvisos extends StatelessWidget {
  const SelectorAvisos({super.key, required this.avisos, required this.alCambiar, required this.conFecha});

  final List<Duration> avisos;
  final ValueChanged<List<Duration>> alCambiar;

  /// Sin fecha el recordatorio no puede sonar: se avisa debajo.
  final bool conFecha;

  void _poner(BuildContext context, List<Duration> nuevos) {
    // Al poner el primero en el teléfono se pide el permiso de notificaciones.
    if (avisos.isEmpty && nuevos.isNotEmpty) context.read<RecordatoriosNotifier>().pedirPermiso();
    alCambiar(nuevos..sort((a, b) => b.compareTo(a)));
  }

  Future<void> _personalizado(BuildContext context) async {
    final d = await showDialog<Duration>(
      context: context,
      builder: (_) => const _DialogoPersonalizado(inicial: Duration(hours: 1)),
    );
    if (d == null || avisos.contains(d) || !context.mounted) return;
    _poner(context, [...avisos, d]);
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final lleno = avisos.length >= maximoAvisosPorPendiente;
    final otros = avisos.where((d) => !avisosSugeridos.contains(d));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final d in avisosSugeridos)
              FilterChip(
                label: Text(antelacionCorta(d)),
                selected: avisos.contains(d),
                onSelected: (si) {
                  if (si && lleno) return;
                  _poner(context, si ? [...avisos, d] : avisos.where((x) => x != d).toList());
                },
              ),
            for (final d in otros)
              InputChip(
                avatar: Icon(Icons.tune_rounded, size: 16, color: esquema.primary),
                label: Text(antelacionCorta(d)),
                selected: true,
                showCheckmark: false,
                onDeleted: () => _poner(context, avisos.where((x) => x != d).toList()),
              ),
            ActionChip(
              avatar: const Icon(Icons.add_alarm_rounded, size: 18),
              label: const Text('Personalizado'),
              onPressed: lleno ? null : () => _personalizado(context),
            ),
          ],
        ),
        if (avisos.isNotEmpty || !conFecha)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              !conFecha
                  ? 'Ponle fecha para que suene. Sin hora se toma a las $horaSinHora:00.'
                  : 'Avisará ${avisos.map(describirAntelacion).join(', ').replaceAll(' antes', '')} antes, '
                      'en el teléfono de cada responsable.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
            ),
          ),
      ],
    );
  }
}
