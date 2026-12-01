import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/avisos_correo.dart';
import '../state/panel_notifier.dart';
import '../theme/tema.dart';

/// Resumen semanal por correo: a quién se manda, qué día y a qué hora.
class EditorAvisos extends StatefulWidget {
  const EditorAvisos({super.key});

  @override
  State<EditorAvisos> createState() => _EditorAvisosState();
}

class _EditorAvisosState extends State<EditorAvisos> {
  AvisosCorreo? _avisos;
  final _correos = <String, TextEditingController>{};
  bool _ocupado = true;
  String _mensaje = '';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    for (final c in _correos.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _usar(AvisosCorreo a) {
    _avisos = a;
    for (final e in a.correos.entries) {
      (_correos[e.key] ??= TextEditingController()).text = e.value;
    }
  }

  Future<void> _cargar() async {
    final notifier = context.read<PanelNotifier>();
    try {
      final a = await notifier.leerAvisos();
      if (!mounted) return;
      setState(() {
        _usar(a);
        _mensaje = '';
      });
    } on Object catch (e) {
      if (mounted) setState(() => _mensaje = PanelNotifier.explicarError(e));
    }
    if (mounted) setState(() => _ocupado = false);
  }

  AvisosCorreo _conCorreos(AvisosCorreo a) =>
      a.copyWith(correos: {for (final e in a.correos.keys) e: _correos[e]?.text.trim() ?? ''});

  Future<void> _guardar() async {
    final a = _avisos;
    if (a == null) return;
    final nuevo = _conCorreos(a);
    final malo = nuevo.correos.entries
        .where((e) => e.value.isNotEmpty && !RegExp(r'^[^\s@,;]+@[^\s@,;]+\.[^\s@,;]+$').hasMatch(e.value));
    if (malo.isNotEmpty) {
      setState(() => _mensaje = 'El correo de ${malo.first.key} no es válido.');
      return;
    }
    if (nuevo.semanal && !nuevo.hayCorreo) {
      setState(() => _mensaje = 'Escribe al menos un correo para activar el resumen.');
      return;
    }
    final notifier = context.read<PanelNotifier>();
    setState(() {
      _ocupado = true;
      _mensaje = 'Guardando…';
    });
    try {
      final r = await notifier.guardarAvisos(nuevo);
      if (!mounted) return;
      setState(() {
        _usar(r);
        _mensaje = r.semanal
            ? 'Listo: el resumen llegará cada ${AvisosCorreo.nombresDias[r.dia - 1]} a las ${r.horaSemanal}:00.'
            : 'Guardado. El resumen semanal está apagado.';
      });
    } on Object catch (e) {
      if (mounted) setState(() => _mensaje = PanelNotifier.explicarError(e));
    }
    if (mounted) setState(() => _ocupado = false);
  }

  Future<void> _enviarAhora() async {
    final notifier = context.read<PanelNotifier>();
    setState(() {
      _ocupado = true;
      _mensaje = 'Enviando…';
    });
    try {
      final n = await notifier.enviarResumenSemanal();
      if (mounted) setState(() => _mensaje = 'Resumen enviado a $n ${n == 1 ? 'persona' : 'personas'}.');
    } on Object catch (e) {
      if (mounted) setState(() => _mensaje = PanelNotifier.explicarError(e));
    }
    if (mounted) setState(() => _ocupado = false);
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final a = _avisos;
    final mensaje = AnimatedSize(
      duration: Medidas.duracion,
      child: _mensaje.isEmpty
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_mensaje, style: TextStyle(color: esquema.onSurfaceVariant)),
            ),
    );
    if (a == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_ocupado)
            const LinearProgressIndicator()
          else
            OutlinedButton(onPressed: _cargar, child: const Text('Reintentar')),
          mensaje,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Enviar el resumen cada semana'),
          subtitle: const Text('Completadas en los últimos 7 días, atrasadas y pendientes de los próximos 7.'),
          value: a.semanal,
          onChanged: _ocupado ? null : (v) => setState(() => _avisos = a.copyWith(semanal: v)),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: DropdownButtonFormField<int>(
                initialValue: a.dia,
                decoration: const InputDecoration(labelText: 'Día', prefixIcon: Icon(Icons.today_outlined)),
                items: [
                  for (var d = 1; d <= 7; d++)
                    DropdownMenuItem(value: d, child: Text(_mayuscula(AvisosCorreo.nombresDias[d - 1]))),
                ],
                onChanged: _ocupado ? null : (v) => setState(() => _avisos = a.copyWith(dia: v)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<int>(
                initialValue: a.horaSemanal,
                decoration: const InputDecoration(labelText: 'Hora', prefixIcon: Icon(Icons.schedule_rounded)),
                items: [
                  for (var h = 0; h < 24; h++)
                    DropdownMenuItem(value: h, child: Text('${h.toString().padLeft(2, '0')}:00')),
                ],
                onChanged: _ocupado ? null : (v) => setState(() => _avisos = a.copyWith(horaSemanal: v)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Correos', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Text('Cada persona recibe su propio resumen. Deja vacío a quien no lo quiera.',
            style: TextStyle(color: esquema.onSurfaceVariant, fontSize: 12.5)),
        for (final nombre in a.correos.keys)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TextField(
              controller: _correos[nombre],
              enabled: !_ocupado,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: nombre, prefixIcon: const Icon(Icons.alternate_email_rounded)),
            ),
          ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _ocupado ? null : _enviarAhora,
                icon: const Icon(Icons.send_outlined),
                label: const Text('Enviar ahora'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: _ocupado ? null : _guardar,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Guardar'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text('«Enviar ahora» usa los correos ya guardados.',
            style: TextStyle(color: esquema.onSurfaceVariant, fontSize: 12)),
        mensaje,
      ],
    );
  }

  static String _mayuscula(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
