import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/fechas.dart';
import '../../domain/entities/nuevo_pendiente.dart';
import '../../domain/entities/persona.dart';
import '../state/ajustes_notifier.dart';
import '../state/panel_notifier.dart';

class FormularioPage extends StatefulWidget {
  const FormularioPage({super.key, this.fechaInicial});

  final DateTime? fechaInicial;

  @override
  State<FormularioPage> createState() => _FormularioPageState();
}

class _FormularioPageState extends State<FormularioPage> {
  final _clave = GlobalKey<FormState>();
  final _tarea = TextEditingController();
  final _notas = TextEditingController();
  final Set<Persona> _responsables = {};
  String? _estado;
  String? _prioridad;
  String? _local;
  DateTime? _fecha;
  TimeOfDay? _hora;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _fecha = widget.fechaInicial;
    _responsables.add(context.read<AjustesNotifier>().conexion?.yo ?? Persona.mateo);
  }

  @override
  void dispose() {
    _tarea.dispose();
    _notas.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_clave.currentState!.validate()) return;
    if (_responsables.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Indica al menos un responsable.')));
      return;
    }
    setState(() => _guardando = true);
    final estado = context.read<PanelNotifier>();
    final opciones = estado.panel!.configuracion.opciones;
    final ok = await estado.agregar(NuevoPendiente(
      tarea: _tarea.text,
      estado: _estado ?? opciones.estados.first,
      prioridad: _prioridad ?? (opciones.prioridades.contains('Medio') ? 'Medio' : opciones.prioridades.first),
      responsables: _responsables.toList(),
      locales: _local == null ? const [] : [_local!],
      fecha: _fecha,
      hora: _hora == null ? '' : horaTexto(_hora!.hour, _hora!.minute),
      notas: _notas.text.trim(),
    ));
    if (!mounted) return;
    setState(() => _guardando = false);
    if (ok) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(estado.error ?? 'No se pudo guardar.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final opciones = context.read<PanelNotifier>().panel?.configuracion.opciones;
    if (opciones == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Carga el panel primero.')));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo pendiente')),
      body: Form(
        key: _clave,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _tarea,
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Tarea', border: OutlineInputBorder()),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Escribe el nombre de la tarea.' : null,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final p in context.read<PanelNotifier>().personal.personas)
                  FilterChip(
                    label: Text(p.nombre),
                    selected: _responsables.contains(p),
                    onSelected: (v) => setState(() => v ? _responsables.add(p) : _responsables.remove(p)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _estado ?? opciones.estados.first,
              decoration: const InputDecoration(labelText: 'Estado', border: OutlineInputBorder()),
              items: [for (final e in opciones.estados) DropdownMenuItem(value: e, child: Text(e))],
              onChanged: (v) => setState(() => _estado = v),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _prioridad ?? (opciones.prioridades.contains('Medio') ? 'Medio' : opciones.prioridades.first),
              decoration: const InputDecoration(labelText: 'Prioridad', border: OutlineInputBorder()),
              items: [for (final e in opciones.prioridades) DropdownMenuItem(value: e, child: Text(e))],
              onChanged: (v) => setState(() => _prioridad = v),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _local,
              decoration: const InputDecoration(labelText: 'Local', border: OutlineInputBorder()),
              items: [for (final e in opciones.locales) DropdownMenuItem(value: e, child: Text(e))],
              onChanged: (v) => setState(() => _local = v),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.event),
                    label: Text(_fecha == null ? 'Fecha' : fechaCorta(_fecha!)),
                    onPressed: () async {
                      final hoy = soloDia(DateTime.now());
                      final f = await showDatePicker(
                        context: context,
                        initialDate: _fecha ?? hoy,
                        firstDate: DateTime(hoy.year - 1),
                        lastDate: DateTime(hoy.year + 3),
                      );
                      if (f != null) setState(() => _fecha = f);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.schedule),
                    label: Text(_hora == null ? 'Hora' : horaTexto(_hora!.hour, _hora!.minute)),
                    onPressed: () async {
                      final h = await showTimePicker(context: context, initialTime: _hora ?? TimeOfDay.now());
                      if (h != null) setState(() => _hora = h);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notas,
              maxLength: 500,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Notas', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _guardando ? null : _guardar,
              child: Text(_guardando ? 'Guardando…' : 'Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}
