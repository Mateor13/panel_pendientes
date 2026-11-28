import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/fechas.dart';
import '../../domain/entities/cambios_pendiente.dart';
import '../../domain/entities/persona.dart';
import '../state/panel_notifier.dart';

/// Hoja inferior para cambiar varios pendientes a la vez.
Future<void> mostrarHojaLote(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => ChangeNotifierProvider<PanelNotifier>.value(
      value: context.read<PanelNotifier>(),
      child: const _HojaLote(),
    ),
  );
}

class _HojaLote extends StatefulWidget {
  const _HojaLote();

  @override
  State<_HojaLote> createState() => _HojaLoteState();
}

class _HojaLoteState extends State<_HojaLote> {
  String? _estado;
  String? _prioridad;
  DateTime? _fecha;
  Persona? _persona;
  bool _aplicando = false;

  bool get _vacio => _estado == null && _prioridad == null && _fecha == null && _persona == null;

  Future<void> _aplicar() async {
    final notifier = context.read<PanelNotifier>();
    final mensajero = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context);
    setState(() => _aplicando = true);
    final resumen = await notifier.aplicarLote(CambiosPendiente(
      estado: _estado,
      prioridad: _prioridad,
      fecha: _fecha,
      responsables: _persona == null ? null : [_persona!],
    ));
    navegador.pop();
    mensajero.showSnackBar(SnackBar(content: Text(resumen)));
  }

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<PanelNotifier>();
    final op = notifier.panel?.configuracion.opciones;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Cambiar ${notifier.seleccion.length} pendientes', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _estado,
            decoration: const InputDecoration(labelText: 'Estado', border: OutlineInputBorder()),
            items: [for (final e in op?.estados ?? const <String>[]) DropdownMenuItem(value: e, child: Text(e))],
            onChanged: (v) => setState(() => _estado = v),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _prioridad,
            decoration: const InputDecoration(labelText: 'Prioridad', border: OutlineInputBorder()),
            items: [for (final e in op?.prioridades ?? const <String>[]) DropdownMenuItem(value: e, child: Text(e))],
            onChanged: (v) => setState(() => _prioridad = v),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<Persona>(
            value: _persona,
            decoration: const InputDecoration(labelText: 'Asignar a', border: OutlineInputBorder()),
            items: [for (final p in notifier.personal.personas) DropdownMenuItem(value: p, child: Text(p.nombre))],
            onChanged: (v) => setState(() => _persona = v),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.event),
            label: Text(_fecha == null ? 'Mover a otra fecha' : fechaCorta(_fecha!)),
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
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _vacio || _aplicando ? null : _aplicar,
            child: Text(_aplicando ? 'Aplicando…' : 'Aplicar'),
          ),
        ],
      ),
    );
  }
}
