import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/fechas.dart';
import '../../domain/entities/checklist_item.dart';
import '../../domain/entities/nuevo_pendiente.dart';
import '../../domain/entities/plantilla.dart';
import '../../domain/entities/persona.dart';
import '../state/ajustes_notifier.dart';
import '../state/panel_notifier.dart';
import '../theme/tema.dart';
import '../widgets/colores.dart';
import '../widgets/comunes.dart';
import '../widgets/editor_checklist.dart';
import '../widgets/editor_recordatorios.dart';
import 'detalle_page.dart' show pedirTexto;

class FormularioPage extends StatefulWidget {
  const FormularioPage({super.key, this.fechaInicial, this.inicial, this.esCopia = false});

  final DateTime? fechaInicial;

  /// Datos con los que arranca el formulario (una copia de otro pendiente, por ejemplo).
  final NuevoPendiente? inicial;

  /// Viene de «Duplicar» (solo cambia el título).
  final bool esCopia;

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
  List<String> _locales = [];
  DateTime? _fecha;
  TimeOfDay? _hora;
  bool _guardando = false;
  List<ChecklistItem> _pasos = [];
  List<String> _etiquetas = [];
  List<Duration> _avisos = [];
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
      _responsables.add(context.read<AjustesNotifier>().yo ?? Persona.mateo);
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
    _locales = [...n.locales];
    _fecha = n.fecha ?? _fecha;
    final partes = n.hora.split(':');
    _hora = partes.length == 2 && int.tryParse(partes[0]) != null && int.tryParse(partes[1]) != null
        ? TimeOfDay(hour: int.parse(partes[0]), minute: int.parse(partes[1]))
        : null;
    _pasos = [
      for (var i = 0; i < n.pasos.length; i++) ChecklistItem(texto: n.pasos[i], hecho: n.pasosHechos.contains(i)),
    ];
    _etiquetas = [...n.etiquetas];
    _avisos = [...n.avisos];
    // Si ese valor ya no es una opción (se quitó en Ajustes), se deja el predeterminado en vez de romper el selector.
    final op = context.read<PanelNotifier>().panel?.configuracion.opciones;
    if (op != null) {
      if (_estado != null && !op.estados.contains(_estado)) _estado = null;
      if (_prioridad != null && !op.prioridades.contains(_prioridad)) _prioridad = null;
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
          locales: _locales,
          notas: _notas.text.trim(),
          pasos: [for (final x in _pasos) x.texto],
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
      locales: _locales,
      fecha: _fecha,
      hora: _hora == null ? '' : horaTexto(_hora!.hour, _hora!.minute),
      notas: _notas.text.trim(),
      pasos: [for (final x in _pasos) x.texto],
      pasosHechos: {for (var i = 0; i < _pasos.length; i++) if (_pasos[i].hecho) i},
      etiquetas: _etiquetas,
      avisos: _avisos,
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
    final esquema = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Icon(Icons.auto_awesome_mosaic_outlined, color: esquema.primary),
          title: const Text('Plantillas', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
            plantillas.isEmpty ? 'Guarda este pendiente para reutilizarlo' : '${plantillas.length} guardadas',
            style: TextStyle(color: esquema.onSurfaceVariant, fontSize: 12),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            if (plantillas.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final p in plantillas)
                    ChoiceChip(
                      label: Text(p.nombre),
                      selected: _plantillaElegida == p,
                      onSelected: (v) => setState(() => _plantillaElegida = v ? p : null),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  FilledButton.tonalIcon(
                    onPressed: _plantillaElegida == null ? null : () => _aplicarPlantilla(_plantillaElegida!),
                    icon: const Icon(Icons.download_done_rounded, size: 18),
                    label: const Text('Aplicar'),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Borrar plantilla',
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: _plantillaElegida == null
                        ? null
                        : () async {
                            await context.read<PanelNotifier>().borrarPlantilla(_plantillaElegida!.nombre);
                            setState(() => _plantillaElegida = null);
                          },
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nombrePlantilla,
                    maxLength: 40,
                    decoration: const InputDecoration(
                      hintText: 'Nombre de la plantilla',
                      isDense: true,
                      counterText: '',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(onPressed: _guardarPlantilla, child: const Text('Guardar')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Responsable que no está en el personal: basta con escribir su nombre.
  Future<void> _agregarOtraPersona() async {
    final nombre = await pedirTexto(context, titulo: 'Otra persona', pista: 'Nombre', maxLength: 40);
    final n = nombre?.trim().replaceAll(',', ' ') ?? '';
    if (n.isEmpty || !mounted) return;
    final personal = context.read<PanelNotifier>().personal;
    // Si el nombre es de alguien del personal, se marca a esa persona.
    setState(() => _responsables.add(personal.de(n) ?? Persona(n)));
  }

  Future<void> _elegirFecha() async {
    final hoy = soloDia(DateTime.now());
    final f = await showDatePicker(
      context: context,
      initialDate: _fecha ?? hoy,
      firstDate: DateTime(hoy.year - 1),
      lastDate: DateTime(hoy.year + 3),
    );
    if (f != null) setState(() => _fecha = f);
  }

  Future<void> _elegirHora() async {
    final h = await showTimePicker(context: context, initialTime: _hora ?? TimeOfDay.now());
    if (h != null) setState(() => _hora = h);
  }

  static Color _colorPrioridad(String p) {
    final c = colorDePrioridad(p);
    return c == Colors.transparent ? const Color(0xFF94A3B8) : c;
  }

  @override
  Widget build(BuildContext context) {
    final notifier = context.read<PanelNotifier>();
    final opciones = notifier.panel?.configuracion.opciones;
    if (opciones == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Vacio(icono: Icons.cloud_off_rounded, titulo: 'Carga el panel primero'),
      );
    }
    final esquema = Theme.of(context).colorScheme;
    final personal = notifier.personal;
    final estadoActual = _estado ?? opciones.estados.first;
    final prioridadActual =
        _prioridad ?? (opciones.prioridades.contains('Medio') ? 'Medio' : opciones.prioridades.first);
    const sinBorde = InputBorder.none;

    return Scaffold(
      backgroundColor: esquema.surfaceContainerLow,
      appBar: AppBar(
        backgroundColor: esquema.surfaceContainerLow,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Cancelar',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          widget.esCopia ? 'Nuevo pendiente (copia)' : 'Nuevo pendiente',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 38)),
              onPressed: _guardando ? null : _guardar,
              child: Text(_guardando ? 'Guardando…' : 'Crear'),
            ),
          ),
        ],
      ),
      body: Form(
        key: _clave,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            Centrado(
              ancho: 720,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _tarea,
                    maxLength: 200,
                    autofocus: widget.inicial == null,
                    maxLines: null,
                    style: Theme.of(context).textTheme.headlineSmall,
                    decoration: InputDecoration(
                      hintText: 'Sin título',
                      hintStyle: Theme.of(context).textTheme.headlineSmall?.copyWith(color: esquema.outline),
                      filled: false,
                      border: sinBorde,
                      enabledBorder: sinBorde,
                      focusedBorder: sinBorde,
                      errorBorder: sinBorde,
                      focusedErrorBorder: sinBorde,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      counterText: '',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Escribe el nombre de la tarea.' : null,
                  ),
                  const SizedBox(height: 8),
                  _Fila(
                    icono: Icons.people_outline_rounded,
                    nombre: 'Responsables',
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final p in personal.personas)
                          FilterChip(
                            avatar: AvatarPersona(nombre: p.nombre, personal: personal, tamano: 20),
                            label: Text(p.nombre),
                            selected: _responsables.contains(p),
                            side: BorderSide(
                              color:
                                  _responsables.contains(p) ? colorDeGrupo(p.nombre, personal) : esquema.outlineVariant,
                            ),
                            selectedColor: fondoSuave(context, colorDeGrupo(p.nombre, personal)),
                            onSelected: (v) => setState(() => v ? _responsables.add(p) : _responsables.remove(p)),
                          ),
                        // Personas de fuera del personal: se quitan con la X.
                        for (final p in _responsables.where((r) => !personal.personas.contains(r)))
                          InputChip(
                            avatar: AvatarPersona(nombre: p.nombre, personal: personal, tamano: 20),
                            label: Text(p.nombre),
                            onDeleted: () => setState(() => _responsables.remove(p)),
                          ),
                        ActionChip(
                          avatar: const Icon(Icons.person_add_alt_rounded, size: 18),
                          label: const Text('Otra persona'),
                          onPressed: _agregarOtraPersona,
                        ),
                      ],
                    ),
                  ),
                  _Fila(
                    icono: Icons.radio_button_checked_rounded,
                    nombre: 'Estado',
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final e in opciones.estados)
                          _Opcion(
                            elegida: e == estadoActual,
                            color: colorDeEstado(e),
                            alTocar: () => setState(() => _estado = e),
                            child: PildoraEstado(e, grande: true),
                          ),
                      ],
                    ),
                  ),
                  _Fila(
                    icono: Icons.flag_outlined,
                    nombre: 'Prioridad',
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final e in opciones.prioridades)
                          _Opcion(
                            elegida: e == prioridadActual,
                            color: _colorPrioridad(e),
                            alTocar: () => setState(() => _prioridad = e),
                            child:
                                Pildora(texto: e, icono: Icons.flag_rounded, grande: true, color: _colorPrioridad(e)),
                          ),
                      ],
                    ),
                  ),
                  _Fila(
                    icono: Icons.event_outlined,
                    nombre: 'Fecha',
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        InputChip(
                          avatar: const Icon(Icons.calendar_today_rounded, size: 16),
                          label: Text(_fecha == null ? 'Elegir fecha' : fechaAmigable(_fecha!)),
                          onPressed: _elegirFecha,
                          onDeleted: _fecha == null ? null : () => setState(() => _fecha = null),
                        ),
                        InputChip(
                          avatar: const Icon(Icons.schedule_rounded, size: 16),
                          label: Text(_hora == null ? 'Hora' : horaTexto(_hora!.hour, _hora!.minute)),
                          onPressed: _elegirHora,
                          onDeleted: _hora == null ? null : () => setState(() => _hora = null),
                        ),
                      ],
                    ),
                  ),
                  _Fila(
                    icono: Icons.notifications_none_rounded,
                    nombre: 'Recordatorio',
                    child: SelectorAvisos(
                      avisos: _avisos,
                      conFecha: _fecha != null,
                      alCambiar: (v) => setState(() => _avisos = v),
                    ),
                  ),
                  _Fila(
                    icono: Icons.place_outlined,
                    nombre: 'Locales',
                    child: SelectorLocales(
                      opciones: opciones.locales,
                      elegidos: _locales,
                      alCambiar: (v) => setState(() => _locales = v),
                    ),
                  ),
                  if (_etiquetas.isNotEmpty)
                    _Fila(
                      icono: Icons.sell_outlined,
                      nombre: 'Etiquetas',
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [for (final e in _etiquetas) Pildora(texto: '#$e', color: colorDeEtiqueta(e))],
                      ),
                    ),
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 16),
                  TituloSeccion('Checklist',
                      icono: Icons.checklist_rounded, cantidad: _pasos.isEmpty ? null : _pasos.length),
                  const SizedBox(height: 4),
                  EditorChecklist(
                    pasos: _pasos,
                    alCambiar: (v) => setState(() => _pasos = v),
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 16),
                  const TituloSeccion('Notas', icono: Icons.notes_rounded),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _notas,
                    maxLength: 500,
                    minLines: 3,
                    maxLines: 8,
                    decoration: const InputDecoration(hintText: 'Agrega detalles, enlaces o @menciones…'),
                  ),
                  const SizedBox(height: 16),
                  _seccionPlantillas(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fila de propiedad del formulario: el nombre a la izquierda (o arriba en pantallas angostas).
class _Fila extends StatelessWidget {
  const _Fila({required this.icono, required this.nombre, required this.child});

  final IconData icono;
  final String nombre;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final etiqueta = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 17, color: esquema.onSurfaceVariant),
        const SizedBox(width: 10),
        Text(nombre, style: TextStyle(color: esquema.onSurfaceVariant)),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: LayoutBuilder(
        builder: (context, caja) => caja.maxWidth >= 480
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(padding: const EdgeInsets.only(top: 6), child: SizedBox(width: 150, child: etiqueta)),
                  Expanded(child: child),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [etiqueta, const SizedBox(height: 8), child],
              ),
      ),
    );
  }
}

/// Opción elegible: borde de color cuando está marcada, atenuada si no.
class _Opcion extends StatelessWidget {
  const _Opcion({required this.elegida, required this.color, required this.alTocar, required this.child});

  final bool elegida;
  final Color color;
  final VoidCallback alTocar;
  final Widget child;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: alTocar,
        child: AnimatedContainer(
          duration: Medidas.duracion,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: elegida ? color : Colors.transparent, width: 2),
          ),
          child: AnimatedOpacity(duration: Medidas.duracion, opacity: elegida ? 1 : 0.55, child: child),
        ),
      );
}
