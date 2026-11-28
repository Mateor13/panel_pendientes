import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/fechas.dart';
import '../../domain/entities/nuevo_pendiente.dart';
import '../state/panel_notifier.dart';
import '../widgets/texto_enlazado.dart';
import 'formulario_page.dart';

/// Detalle de un pendiente: estado, fecha, checklist y comentarios.
class DetallePage extends StatefulWidget {
  const DetallePage({super.key, required this.tarea});

  final String tarea;

  @override
  State<DetallePage> createState() => _DetallePageState();
}

class _DetallePageState extends State<DetallePage> {
  final _comentario = TextEditingController();

  @override
  void dispose() {
    _comentario.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha(BuildContext context) async {
    final estado = context.read<PanelNotifier>();
    final p = estado.actual(widget.tarea);
    if (p == null) return;
    final hoy = soloDia(DateTime.now());
    final fecha = await showDatePicker(
      context: context,
      initialDate: p.fecha ?? hoy,
      firstDate: DateTime(hoy.year - 1),
      lastDate: DateTime(hoy.year + 3),
    );
    if (fecha != null) await estado.reprogramar(p, fecha);
  }

  void _duplicar(BuildContext context) {
    final estado = context.read<PanelNotifier>();
    final p = estado.actual(widget.tarea);
    final panel = estado.panel;
    if (p == null || panel == null) return;
    final personas = estado.personal.involucradas(p.responsables);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => FormularioPage(
        inicial: NuevoPendiente.copiaDe(
          p,
          responsables: personas.isEmpty ? [estado.personal.personas.first] : personas,
          estadoInicial: panel.configuracion.opciones.estados.first,
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    final p = estado.actual(widget.tarea);
    if (p == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Este pendiente ya no existe.')));
    }
    final estados = estado.panel?.configuracion.opciones.estados ?? const <String>[];
    return Scaffold(
      appBar: AppBar(
        title: Text(p.tarea, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(icon: const Icon(Icons.copy_all), tooltip: 'Duplicar', onPressed: () => _duplicar(context)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(p.responsables.join(', '), style: Theme.of(context).textTheme.bodyMedium),
          if (p.estaEstancada(DateTime.now()))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('⏳ Sin cambios desde hace ${p.diasSinCambio(DateTime.now())} días',
                  style: TextStyle(color: Theme.of(context).colorScheme.tertiary)),
            ),
          if (p.estaBloqueada && p.bloqueo != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.block),
              title: Text(p.bloqueo!.motivo.isEmpty ? 'En espera' : p.bloqueo!.motivo),
              subtitle: Text([
                if (p.bloqueo!.quien.isNotEmpty) 'Desbloquea: ${p.bloqueo!.quien}',
                if (p.bloqueo!.tieneDependencia) 'Espera a: ${p.bloqueo!.dependeDe}',
              ].join(' · ')),
            ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: estados.contains(p.estado) ? p.estado : null,
            decoration: const InputDecoration(labelText: 'Estado', border: OutlineInputBorder()),
            items: [for (final e in estados) DropdownMenuItem(value: e, child: Text(e))],
            onChanged: (v) {
              if (v != null) context.read<PanelNotifier>().cambiarEstado(p, v);
            },
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(p.fecha == null ? 'Sin fecha' : '${fechaCorta(p.fecha!)} ${p.hora}'.trim()),
            trailing: const Icon(Icons.edit_calendar),
            onTap: () => _elegirFecha(context),
          ),
          if (p.local.isNotEmpty) ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.place), title: Text(p.local)),
          if (p.notas.isNotEmpty)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.notes),
              title: TextoEnlazado(p.notas, personal: estado.personal.nombres),
            ),
          if (p.checklist.isNotEmpty) ...[
            const Divider(),
            Text('Checklist (${p.pasosHechos}/${p.checklist.length})', style: Theme.of(context).textTheme.titleMedium),
            for (var i = 0; i < p.checklist.length; i++)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: p.checklist[i].hecho,
                title: Text(p.checklist[i].texto),
                onChanged: (_) => context.read<PanelNotifier>().alternarPaso(p, i),
              ),
          ],
          const Divider(),
          Text('Comentarios', style: Theme.of(context).textTheme.titleMedium),
          for (final c in p.comentarios)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: TextoEnlazado(c.texto, personal: estado.personal.nombres),
              subtitle: Text('${c.autor} · ${c.fecha.replaceFirst('T', ' ')}'),
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _comentario,
                  maxLength: 500,
                  decoration: const InputDecoration(hintText: 'Comentario (usa @nombre para avisar)', counterText: ''),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.send),
                onPressed: () async {
                  final texto = _comentario.text;
                  if (texto.trim().isEmpty) return;
                  _comentario.clear();
                  await context.read<PanelNotifier>().comentar(p, texto);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
