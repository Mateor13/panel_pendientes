import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/fechas.dart';
import '../../domain/entities/nuevo_pendiente.dart';
import '../../domain/entities/plantilla.dart';
import '../../domain/entities/persona.dart';
import '../state/ajustes_notifier.dart';
import '../state/panel_notifier.dart';

class FormularioPage extends StatefulWidget {
  const FormularioPage({super.key, this.fechaInicial, this.inicial});

  final DateTime? fechaInicial;

  /// Datos con los que arranca el formulario (una copia de otro pendiente, por ejemplo).
  final NuevoPendiente? inicial;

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
  List<String> _pasos = [];
  List<String> _etiquetas = [];
  final _nombrePlantilla = TextEditingController();
  Plantilla? _plantillaElegida;

  @override
  void initState() {
    super.initState();
    _fecha = widget.fechaInicial;
    final i = widget.inicial;
    if (i != null) {
      _cargar(i);
    } else {
      _responsables.add(context.read<AjustesNotifier>().conexion?.yo ?? Persona.mateo);
    }
  }

  /// Rellena el formulario con los datos de [n].
  void _cargar(NuevoPendiente n) {
    _tarea.text = n.tarea;
    _notas.text = n.notas;
    _responsables
      ..clear()
      ..addAll(n.responsables);
    _estado = n.estado.isEmpty ? null : n.estado;
    _prioridad = n.prioridad.isEmpty ? null : n.prioridad;
    _local = n.locales.isEmpty ? null : n.locales.first;
    _fecha = n.fecha ?? _fecha;
    final partes = n.hora.split(':');
    _hora = partes.length == 2 && int.tryParse(partes[0]) != null && int.tryParse(partes[1]) != null
        ? TimeOfDay(hour: int.parse(partes[0]), minute: int.parse(partes[1]))
        : null;
    _pasos = [...n.pasos];
    _etiquetas = [...n.etiquetas];
    // Si la pestaña no tiene ese valor, se deja el predeterminado en vez de romper el selector.
    final op = context.read<PanelNotifier>().panel?.configuracion.opciones;
    if (op != null) {
      if (_estado != null && !op.estados.contains(_estado)) _estado = null;
      if (_prioridad != null && !op.prioridades.contains(_prioridad)) _prioridad = null;
      if (_local != null && !op.locales.contains(_local)) _local = null;
    }
  }

  void _aplicarPlantilla(Plantilla pl) {
    final notifier = context.read<PanelNotifier>();
    final op = notifier.panel!.configuracion.opciones;
    final personas = notifier.personal.personas.where((p) => pl.responsables.contains(p.nombre)).toList();
    final fecha = _fecha;
    setState(() {
      _cargar(NuevoPendiente.dePlantilla(
        pl,
        responsables: personas.isEmpty ? _responsables.toList() : personas,
        estadoInicial: op.estados.first,
        prioridadPorDefecto: _prioridad ?? (op.prioridades.contains('Medio') ? 'Medio' : op.prioridades.first),
      ));
      _fecha = fecha; // la plantilla no trae fecha: se conserva la que ya había
      _hora = null;
    });
  }

  Future<void> _guardarPlantilla() async {
    final nombre = _nombrePlantilla.text.trim();
    final mensajero = ScaffoldMessenger.of(context);
    if (nombre.isEmpty) {
      mensajero.showSnackBar(const SnackBar(content: Text('Ponle un nombre a la plantilla.')));
      return;
    }
    final error = await context.read<PanelNotifier>().guardarPlantilla(Plantilla(
          nombre: nombre.length > 40 ? nombre.substring(0, 40) : nombre,
          tarea: _tarea.text.trim(),
          prioridad: _prioridad ?? '',
          responsables: _responsables.map((p) => p.nombre).toList(),
          locales: _local == null ? const [] : [_local!],
          notas: _notas.text.trim(),
          pasos: _pasos,
          etiquetas: _etiquetas,
        ));
    _nombrePlantilla.clear();
    mensajero.showSnackBar(SnackBar(content: Text(error ?? 'Plantilla «$nombre» guardada.')));
  }

  @override
  void dispose() {
    _tarea.dispose();
    _notas.dispose();
    _nombrePlantilla.dispose();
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
      pasos: _pasos,
      etiquetas: _etiquetas,
    ));
    if (!mounted) return;
    setState(() => _guardando = false);
    if (ok) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(estado.error ?? 'No se pudo guardar.')));
    }
  }

  Widget _seccionPlantillas(BuildContext context) {
    final plantillas = context.watch<PanelNotifier>().plantillas;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: const Text('Plantillas'),
      children: [
        if (plantillas.isNotEmpty)
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<Plantilla>(
                  value: plantillas.contains(_plantillaElegida) ? _plantillaElegida : null,
                  decoration: const InputDecoration(labelText: 'Elegir plantilla', border: OutlineInputBorder(), isDense: true),
                  items: [for (final p in plantillas) DropdownMenuItem(value: p, child: Text(p.nombre))],
                  onChanged: (v) => setState(() => _plantillaElegida = v),
                ),
              ),
              TextButton(
                onPressed: _plantillaElegida == null ? null : () => _aplicarPlantilla(_plantillaElegida!),
                child: const Text('Aplicar'),
              ),
              IconButton(
                tooltip: 'Borrar plantilla',
                icon: const Icon(Icons.delete_outline),
                onPressed: _plantillaElegida == null
                    ? null
                    : () async {
                        await context.read<PanelNotifier>().borrarPlantilla(_plantillaElegida!.nombre);
                        setState(() => _plantillaElegida = null);
                      },
              ),
            ],
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _nombrePlantilla,
                maxLength: 40,
                decoration: const InputDecoration(
                  labelText: 'Guardar esto como plantilla',
                  border: OutlineInputBorder(),
                  isDense: true,
                  counterText: '',
                ),
              ),
            ),
            TextButton(onPressed: _guardarPlantilla, child: const Text('Guardar')),
          ],
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final opciones = context.read<PanelNotifier>().panel?.configuracion.opciones;
    if (opciones == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Carga el panel primero.')));
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.inicial == null ? 'Nuevo pendiente' : 'Nuevo pendiente (copia)')),
      body: Form(
        key: _clave,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _seccionPlantillas(context),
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
            if (_pasos.isNotEmpty || _etiquetas.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  [
                    if (_pasos.isNotEmpty) '${_pasos.length} pasos de checklist',
                    if (_etiquetas.isNotEmpty) _etiquetas.map((e) => '#$e').join(' '),
                  ].join(' · '),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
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
