import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/fechas.dart';
import '../../domain/entities/bloqueo.dart';
import '../../domain/entities/cambios_pendiente.dart';
import '../../domain/entities/nuevo_pendiente.dart';
import '../../domain/entities/pendiente.dart';
import '../../domain/entities/recordatorio.dart';
import '../../domain/entities/persona.dart';
import '../../domain/entities/personal.dart';
import '../navegacion.dart';
import '../state/panel_notifier.dart';
import '../theme/tema.dart';
import '../widgets/colores.dart';
import '../widgets/comunes.dart';
import '../widgets/editor_checklist.dart';
import '../widgets/editor_recordatorios.dart';
import '../widgets/texto_enlazado.dart';

/// Detalle de un pendiente como una página de Notion: portada, título grande, tabla de propiedades,
/// notas, checklist y comentarios.
class DetallePage extends StatefulWidget {
  const DetallePage({super.key, required this.tarea});

  final String tarea;

  @override
  State<DetallePage> createState() => _DetallePageState();
}

class _DetallePageState extends State<DetallePage> {
  final _comentario = TextEditingController();
  bool _enviando = false;

  /// Nombre actual de la tarea: cambia si se renombra desde aquí.
  late String _tarea = widget.tarea;

  @override
  void dispose() {
    _comentario.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha(BuildContext context) async {
    final estado = context.read<PanelNotifier>();
    final p = estado.actual(_tarea);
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

  /// Guarda cualquier cambio. Al renombrar, la página sigue al pendiente con su nombre nuevo.
  Future<void> _editar(Pendiente p, CambiosPendiente cambios) async {
    final nombre = cambios.tarea?.trim();
    if (nombre != null && nombre.isNotEmpty) setState(() => _tarea = nombre);
    final quedo = await context.read<PanelNotifier>().editar(p, cambios);
    if (mounted && quedo != _tarea) setState(() => _tarea = quedo);
  }

  Future<void> _renombrar(Pendiente p) async {
    final nuevo =
        await pedirTexto(context, titulo: 'Nombre de la tarea', inicial: p.tarea, maxLength: 200, maxLines: 3);
    if (nuevo == null || nuevo.trim().isEmpty || nuevo.trim() == p.tarea) return;
    await _editar(p, CambiosPendiente(tarea: nuevo.trim()));
  }

  Future<void> _editarNotas(Pendiente p) async {
    final nuevo = await pedirTexto(
      context,
      titulo: 'Notas',
      inicial: p.notas,
      maxLength: 2000,
      maxLines: 10,
      pista: 'Escribe una nota… (usa @nombre para mencionar)',
      permitirVacio: true,
    );
    if (nuevo == null || nuevo.trim() == p.notas.trim()) return;
    await _editar(p, CambiosPendiente(notas: nuevo.trim()));
  }

  void _duplicar(BuildContext context) {
    final estado = context.read<PanelNotifier>();
    final p = estado.actual(_tarea);
    final panel = estado.panel;
    if (p == null || panel == null) return;
    final personas = estado.personal.involucradas(p.responsables);
    abrirFormulario(
      context,
      esCopia: true,
      inicial: NuevoPendiente.copiaDe(
        p,
        responsables: personas.isEmpty ? [estado.personal.personas.first] : personas,
        estadoInicial: panel.configuracion.opciones.estados.first,
      ),
    );
  }

  Future<void> _enviarComentario(Pendiente p) async {
    final texto = _comentario.text;
    if (texto.trim().isEmpty) return;
    setState(() => _enviando = true);
    _comentario.clear();
    await context.read<PanelNotifier>().comentar(p, texto);
    if (mounted) setState(() => _enviando = false);
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    final p = estado.actual(_tarea);
    if (p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Vacio(icono: Icons.search_off_rounded, titulo: 'Este pendiente ya no existe'),
      );
    }
    final esquema = Theme.of(context).colorScheme;
    final color = colorDeGrupo(p.grupo, estado.personal);
    final ahora = DateTime.now();

    return Scaffold(
      backgroundColor: esquema.surfaceContainerLow,
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  expandedHeight: 120,
                  backgroundColor: esquema.surfaceContainerLow,
                  leading: IconButton(
                    icon: Icon(Navigator.of(context).canPop() ? Icons.close_rounded : Icons.arrow_back_rounded),
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  actions: [
                    if (estado.guardando)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                            SizedBox(width: 8),
                            Text('Guardando…'),
                          ],
                        ),
                      ),
                    IconButton(
                      icon: const Icon(Icons.copy_all_rounded),
                      tooltip: 'Duplicar',
                      onPressed: () => _duplicar(context),
                    ),
                    const SizedBox(width: 4),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    background: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [color.withAlpha(200), Color.lerp(color, esquema.tertiary, 0.6)!.withAlpha(150)],
                        ),
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Centrado(
                    ancho: 760,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 20, bottom: 14),
                            child: Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: esquema.surfaceContainerLowest,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: esquema.outlineVariant),
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black.withAlpha(20), blurRadius: 12, offset: const Offset(0, 4))
                                ],
                              ),
                              child: Icon(iconoDeEstado(p.estado), size: 30, color: colorDeEstado(p.estado)),
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => _renombrar(p),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    p.tarea,
                                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                          decoration: p.estaCompletada ? TextDecoration.lineThrough : null,
                                        ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(top: 8, left: 8),
                                  child: Icon(Icons.edit_outlined,
                                      size: 20, color: esquema.outline, semanticLabel: 'Cambiar nombre'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          if (estado.error != null)
                            _Aviso(
                              emoji: '⚠️',
                              color: const Color(0xFFDC2626),
                              texto: estado.error!,
                              alCerrar: estado.limpiarError,
                            ),
                          if (p.estaEstancada(ahora))
                            _Aviso(
                              emoji: '⏳',
                              color: const Color(0xFFD97706),
                              texto: 'Sin cambios desde hace ${p.diasSinCambio(ahora)} días.',
                            ),
                          if (p.estaBloqueada && p.bloqueo != null)
                            _Aviso(
                              emoji: '🚧',
                              color: const Color(0xFFDC2626),
                              texto: [
                                p.bloqueo!.motivo.isEmpty ? 'En espera' : p.bloqueo!.motivo,
                                if (p.bloqueo!.quien.isNotEmpty) 'Desbloquea: ${p.bloqueo!.quien}',
                                if (p.bloqueo!.tieneDependencia) 'Espera a: ${p.bloqueo!.dependeDe}',
                              ].join('\n'),
                            ),
                          _Propiedades(
                            pendiente: p,
                            alFecha: () => _elegirFecha(context),
                            alEditar: (c) => _editar(p, c),
                          ),
                          const SizedBox(height: 24),
                          TituloSeccion(
                            'Notas',
                            icono: Icons.notes_rounded,
                            trailing: TextButton.icon(
                              onPressed: () => _editarNotas(p),
                              icon: Icon(p.notas.isEmpty ? Icons.add_rounded : Icons.edit_outlined, size: 18),
                              label: Text(p.notas.isEmpty ? 'Añadir' : 'Editar'),
                            ),
                          ),
                          const SizedBox(height: 10),
                          InkWell(
                            borderRadius: BorderRadius.circular(Medidas.radio),
                            onTap: () => _editarNotas(p),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: esquema.surfaceContainer,
                                borderRadius: BorderRadius.circular(Medidas.radio),
                              ),
                              child: p.notas.isEmpty
                                  ? Text('Toca para añadir una nota.', style: TextStyle(color: esquema.outline))
                                  : TextoEnlazado(p.notas, personal: estado.personal.nombres),
                            ),
                          ),
                          const SizedBox(height: 24),
                          _Checklist(pendiente: p),
                          const SizedBox(height: 24),
                          TituloSeccion('Comentarios', icono: Icons.forum_outlined, cantidad: p.comentarios.length),
                          const SizedBox(height: 8),
                          if (p.comentarios.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text('Aún no hay comentarios.', style: TextStyle(color: esquema.onSurfaceVariant)),
                            ),
                          for (var i = 0; i < p.comentarios.length; i++)
                            Aparecer(
                              retraso: i,
                              child: _Comentario(
                                autor: p.comentarios[i].autor,
                                fecha: p.comentarios[i].fecha.replaceFirst('T', ' '),
                                cuerpo: TextoEnlazado(p.comentarios[i].texto, personal: estado.personal.nombres),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _Redactor(controlador: _comentario, enviando: _enviando, alEnviar: () => _enviarComentario(p)),
        ],
      ),
    );
  }
}

/// Tabla de propiedades: ícono y nombre a la izquierda, valor a la derecha. Todo se puede tocar para editarlo.
class _Propiedades extends StatelessWidget {
  const _Propiedades({required this.pendiente, required this.alFecha, required this.alEditar});

  final Pendiente pendiente;
  final VoidCallback alFecha;
  final ValueChanged<CambiosPendiente> alEditar;

  @override
  Widget build(BuildContext context) {
    final p = pendiente;
    final estado = context.watch<PanelNotifier>();
    final config = estado.panel?.configuracion;
    final opciones = config?.opciones;
    final estados = opciones?.estados ?? const <String>[];
    final prioridades = opciones?.prioridades ?? const <String>[];
    final esquema = Theme.of(context).colorScheme;
    final vacio = Text('Vacío', style: TextStyle(color: esquema.outline));
    final prioridad = colorDePrioridad(p.prioridad);
    Widget lapiz([IconData icono = Icons.edit_outlined]) => Padding(
          padding: const EdgeInsets.only(left: 6),
          child: Icon(icono, size: 16, color: esquema.outline),
        );
    Widget quitar(String que, VoidCallback alQuitar) => IconButton(
          tooltip: 'Quitar $que',
          visualDensity: VisualDensity.compact,
          iconSize: 16,
          color: esquema.outline,
          onPressed: alQuitar,
          icon: const Icon(Icons.close_rounded),
        );

    return Column(
      children: [
        _Propiedad(
          icono: Icons.radio_button_checked_rounded,
          nombre: 'Estado',
          valor: PopupMenuButton<String>(
            tooltip: 'Cambiar estado',
            position: PopupMenuPosition.under,
            onSelected: (v) => context.read<PanelNotifier>().cambiarEstado(p, v),
            itemBuilder: (_) => [
              for (final e in estados)
                PopupMenuItem(
                  value: e,
                  child: Row(
                    children: [
                      PildoraEstado(e, grande: true),
                      const Spacer(),
                      if (e == p.estado) Icon(Icons.check_rounded, size: 18, color: esquema.primary),
                    ],
                  ),
                ),
            ],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                PildoraEstado(p.estado, grande: true),
                const SizedBox(width: 4),
                Icon(Icons.expand_more_rounded, size: 18, color: esquema.onSurfaceVariant),
              ],
            ),
          ),
        ),
        if (p.estaBloqueada || p.bloqueo != null)
          _Propiedad(
            icono: Icons.block_rounded,
            nombre: 'Bloqueo',
            alTocar: () => _editarBloqueo(context, p, alEditar),
            valor: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: p.bloqueo == null || p.bloqueo!.motivo.isEmpty
                      ? Text('¿Por qué está bloqueado?', style: TextStyle(color: esquema.outline))
                      : Text(p.bloqueo!.motivo, overflow: TextOverflow.ellipsis),
                ),
                lapiz(),
              ],
            ),
          ),
        _Propiedad(
          icono: Icons.people_outline_rounded,
          nombre: 'Responsables',
          alTocar: () => _editarResponsables(context, p, alEditar),
          valor: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (p.responsables.isEmpty)
                vacio
              else
                Flexible(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      for (final r in p.responsables)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AvatarPersona(nombre: r, personal: estado.personal, tamano: 22),
                            const SizedBox(width: 6),
                            Text(r, style: const TextStyle(fontWeight: FontWeight.w500)),
                          ],
                        ),
                    ],
                  ),
                ),
              lapiz(),
            ],
          ),
        ),
        _Propiedad(
          icono: Icons.event_outlined,
          nombre: 'Fecha',
          alTocar: alFecha,
          valor: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (p.fecha == null) vacio else InsigniaFecha(pendiente: p),
              lapiz(Icons.edit_calendar_outlined),
              if (p.fecha != null) quitar('la fecha', () => alEditar(const CambiosPendiente(quitarFecha: true))),
            ],
          ),
        ),
        _Propiedad(
          icono: Icons.schedule_rounded,
          nombre: 'Hora',
          alTocar: () => _elegirHora(context, p, alEditar),
          valor: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (p.hora.isEmpty)
                vacio
              else
                Text(p.horaFin.isEmpty ? p.hora : '${p.hora} – ${p.horaFin}',
                    style: const TextStyle(fontWeight: FontWeight.w500)),
              lapiz(),
              if (p.hora.isNotEmpty) quitar('la hora', () => alEditar(const CambiosPendiente(hora: '', horaFin: ''))),
            ],
          ),
        ),
        _Propiedad(
          icono: Icons.notifications_none_rounded,
          nombre: 'Recordatorio',
          alTocar: () => _editarAvisos(context, p, alEditar),
          valor: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (p.avisos.isEmpty)
                vacio
              else
                Flexible(
                  child: Text(
                    p.avisos.map(antelacionCorta).join(' · '),
                    style: const TextStyle(fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              lapiz(),
              if (p.avisos.isNotEmpty)
                quitar('los recordatorios', () => alEditar(const CambiosPendiente(avisos: []))),
            ],
          ),
        ),
        _Propiedad(
          icono: Icons.flag_outlined,
          nombre: 'Prioridad',
          valor: PopupMenuButton<String>(
            tooltip: 'Cambiar prioridad',
            position: PopupMenuPosition.under,
            onSelected: (v) => alEditar(CambiosPendiente(prioridad: v)),
            itemBuilder: (_) => [
              for (final e in prioridades)
                PopupMenuItem(
                  value: e,
                  child: Row(
                    children: [
                      Text(e),
                      const Spacer(),
                      if (e == p.prioridad) Icon(Icons.check_rounded, size: 18, color: esquema.primary),
                    ],
                  ),
                ),
            ],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (p.prioridad.isEmpty)
                  vacio
                else
                  Pildora(
                    texto: p.prioridad,
                    color: prioridad == Colors.transparent ? const Color(0xFF94A3B8) : prioridad,
                    icono: Icons.flag_rounded,
                    grande: true,
                  ),
                const SizedBox(width: 4),
                Icon(Icons.expand_more_rounded, size: 18, color: esquema.onSurfaceVariant),
              ],
            ),
          ),
        ),
        _Propiedad(
          icono: Icons.place_outlined,
          nombre: 'Locales',
          alTocar: () => _editarLocales(context, p),
          valor: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (p.locales.isEmpty)
                vacio
              else
                Flexible(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final l in p.locales)
                        Pildora(texto: l, icono: Icons.place_outlined, color: const Color(0xFF0D9488), grande: true),
                    ],
                  ),
                ),
              lapiz(),
            ],
          ),
        ),
        _Propiedad(
          icono: Icons.sell_outlined,
          nombre: 'Etiquetas',
          alTocar: () => _editarEtiquetas(context, p, alEditar),
          valor: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (p.etiquetas.isEmpty)
                vacio
              else
                Flexible(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final e in p.etiquetas) Pildora(texto: '#$e', color: colorDeEtiqueta(e), grande: true),
                    ],
                  ),
                ),
              lapiz(),
            ],
          ),
        ),
        if (p.ultimoCambio != null)
          _Propiedad(
            icono: Icons.history_rounded,
            nombre: 'Último cambio',
            valor: Text(fechaAmigable(p.ultimoCambio!), style: TextStyle(color: esquema.onSurfaceVariant)),
          ),
      ],
    );
  }
}

/// Diálogo con un campo de texto. Devuelve el texto escrito, o null si se canceló.
Future<String?> pedirTexto(
  BuildContext context, {
  required String titulo,
  String inicial = '',
  String? pista,
  int maxLength = 200,
  int maxLines = 1,
  bool permitirVacio = false,
}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _DialogoTexto(
        titulo: titulo,
        inicial: inicial,
        pista: pista,
        maxLength: maxLength,
        maxLines: maxLines,
        permitirVacio: permitirVacio,
      ),
    );

/// El diálogo es dueño de su controlador: se libera cuando termina la animación de cierre.
class _DialogoTexto extends StatefulWidget {
  const _DialogoTexto({
    required this.titulo,
    required this.inicial,
    required this.pista,
    required this.maxLength,
    required this.maxLines,
    required this.permitirVacio,
  });

  final String titulo;
  final String inicial;
  final String? pista;
  final int maxLength;
  final int maxLines;
  final bool permitirVacio;

  @override
  State<_DialogoTexto> createState() => _DialogoTextoState();
}

class _DialogoTextoState extends State<_DialogoTexto> {
  late final _control = TextEditingController(text: widget.inicial);

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  bool get _valido => widget.permitirVacio || _control.text.trim().isNotEmpty;

  void _aceptar() {
    if (_valido) Navigator.of(context).pop(_control.text);
  }

  @override
  Widget build(BuildContext context) {
    final multilinea = widget.maxLines > 1;
    return AlertDialog(
      title: Text(widget.titulo),
      content: SizedBox(
        width: 480,
        child: TextField(
          controller: _control,
          autofocus: true,
          maxLength: widget.maxLength,
          minLines: multilinea ? 3 : 1,
          maxLines: widget.maxLines,
          keyboardType: multilinea ? TextInputType.multiline : TextInputType.text,
          textInputAction: multilinea ? TextInputAction.newline : TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: multilinea ? null : (_) => _aceptar(),
          decoration: InputDecoration(hintText: widget.pista),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        FilledButton(onPressed: _valido ? _aceptar : null, child: const Text('Guardar')),
      ],
    );
  }
}

String _texto(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

TimeOfDay? _deTexto(String s) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(s.trim());
  return m == null ? null : TimeOfDay(hour: int.parse(m[1]!), minute: int.parse(m[2]!));
}

/// Pide la hora de inicio y, opcionalmente, la de fin.
/// Recordatorios del pendiente: se eligen en una hoja y se guardan al pulsar «Guardar».
Future<void> _editarAvisos(BuildContext context, Pendiente p, ValueChanged<CambiosPendiente> alEditar) async {
  var avisos = [...p.avisos];
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (contexto) => StatefulBuilder(
      builder: (contexto, setState) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Recordatorio', style: Theme.of(contexto).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('Elige uno o varios: cuánto antes de la fecha y hora te avisa el teléfono.',
                  style: TextStyle(color: Theme.of(contexto).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 16),
              SelectorAvisos(
                avisos: avisos,
                conFecha: p.fecha != null,
                alCambiar: (v) => setState(() => avisos = v),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                        onPressed: () => Navigator.of(contexto).pop(), child: const Text('Cancelar')),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                        onPressed: () => Navigator.of(contexto).pop(true), child: const Text('Guardar')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  if (ok != true || avisos.join('|') == p.avisos.join('|')) return;
  alEditar(CambiosPendiente(avisos: avisos));
}

Future<void> _elegirHora(BuildContext context, Pendiente p, ValueChanged<CambiosPendiente> alEditar) async {
  final inicio = await showTimePicker(
    context: context,
    helpText: 'Hora de inicio',
    initialTime: _deTexto(p.hora) ?? const TimeOfDay(hour: 9, minute: 0),
  );
  if (inicio == null || !context.mounted) return;
  final fin = await showTimePicker(
    context: context,
    helpText: 'Hora de fin (opcional: cancela para dejarla sin fin)',
    initialTime: _deTexto(p.horaFin) ?? TimeOfDay(hour: (inicio.hour + 1) % 24, minute: inicio.minute),
  );
  final hora = _texto(inicio);
  var horaFin = fin == null ? '' : _texto(fin);
  // La hora de fin tiene que ser posterior al inicio; si no, se deja sin fin.
  if (horaFin.compareTo(hora) <= 0) horaFin = '';
  alEditar(CambiosPendiente(hora: hora, horaFin: horaFin));
}

/// Elegir responsables: el personal con chips y, aparte, nombres de fuera del personal.
Future<void> _editarResponsables(BuildContext context, Pendiente p, ValueChanged<CambiosPendiente> alEditar) async {
  final elegidos = await showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (_) => _HojaResponsables(inicial: p.responsables, personal: context.read<PanelNotifier>().personal),
  );
  if (elegidos == null || elegidos.isEmpty || elegidos.join('|') == p.responsables.join('|')) return;
  alEditar(CambiosPendiente(responsables: elegidos.map(Persona.new).toList()));
}

class _HojaResponsables extends StatefulWidget {
  const _HojaResponsables({required this.inicial, required this.personal});

  final List<String> inicial;
  final Personal personal;

  @override
  State<_HojaResponsables> createState() => _HojaResponsablesState();
}

class _HojaResponsablesState extends State<_HojaResponsables> {
  late var _elegidos = [...widget.inicial];
  final _otro = TextEditingController();

  @override
  void dispose() {
    _otro.dispose();
    super.dispose();
  }

  bool _marcado(String n) => _elegidos.any((e) => e == n || Personal.coincide(e, n));

  void _agregarOtro() {
    final n = _otro.text.trim();
    if (n.isEmpty || _marcado(n)) return;
    setState(() {
      _elegidos = [..._elegidos, n];
      _otro.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final personal = widget.personal;
    final opciones = [...personal.nombres, ..._elegidos.where((e) => personal.de(e) == null)];
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Responsables', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text('Elige una o varias personas.',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final n in opciones)
                  FilterChip(
                    avatar: AvatarPersona(nombre: n, personal: personal, tamano: 20),
                    label: Text(n),
                    selected: _marcado(n),
                    showCheckmark: false,
                    onSelected: (si) => setState(() {
                      _elegidos = si
                          ? [..._elegidos, n]
                          : _elegidos.where((e) => !(e == n || Personal.coincide(e, n))).toList();
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _otro,
              maxLength: 40,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _agregarOtro(),
              decoration: InputDecoration(
                hintText: 'Otra persona (fuera del personal)',
                counterText: '',
                isDense: true,
                suffixIcon:
                    IconButton(tooltip: 'Agregar', icon: const Icon(Icons.add_rounded), onPressed: _agregarOtro),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _elegidos.isEmpty ? null : () => Navigator.of(context).pop(_elegidos),
                    child: const Text('Guardar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _editarEtiquetas(BuildContext context, Pendiente p, ValueChanged<CambiosPendiente> alEditar) async {
  final texto = await pedirTexto(
    context,
    titulo: 'Etiquetas',
    inicial: p.etiquetas.join(', '),
    pista: 'Separadas por comas (máximo 8): urgente, compras',
    maxLength: 220,
    permitirVacio: true,
  );
  if (texto == null) return;
  final vistas = <String>{};
  final etiquetas = [
    for (final t in texto.split(',').map((e) => e.trim().replaceFirst(RegExp('^#'), '')))
      if (t.isNotEmpty && vistas.add(t.toLowerCase())) t,
  ].take(8).toList();
  if (etiquetas.join('|') == p.etiquetas.join('|')) return;
  alEditar(CambiosPendiente(etiquetas: etiquetas));
}

Future<void> _editarBloqueo(BuildContext context, Pendiente p, ValueChanged<CambiosPendiente> alEditar) async {
  final nuevo = await showDialog<Bloqueo>(
    context: context,
    builder: (_) => _DialogoBloqueo(inicial: p.bloqueo ?? const Bloqueo()),
  );
  if (nuevo == null) return;
  final vacio = nuevo.motivo.isEmpty && nuevo.quien.isEmpty && nuevo.dependeDe.isEmpty;
  alEditar(vacio ? const CambiosPendiente(quitarBloqueo: true) : CambiosPendiente(bloqueo: nuevo));
}

class _DialogoBloqueo extends StatefulWidget {
  const _DialogoBloqueo({required this.inicial});

  final Bloqueo inicial;

  @override
  State<_DialogoBloqueo> createState() => _DialogoBloqueoState();
}

class _DialogoBloqueoState extends State<_DialogoBloqueo> {
  late final _motivo = TextEditingController(text: widget.inicial.motivo);
  late final _quien = TextEditingController(text: widget.inicial.quien);
  late final _depende = TextEditingController(text: widget.inicial.dependeDe);

  @override
  void dispose() {
    _motivo.dispose();
    _quien.dispose();
    _depende.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Bloqueo'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _motivo,
                autofocus: true,
                maxLength: 200,
                decoration: const InputDecoration(labelText: 'Motivo', hintText: '¿Qué lo está frenando?'),
              ),
              TextField(
                controller: _quien,
                maxLength: 40,
                decoration: const InputDecoration(labelText: 'Quién lo desbloquea'),
              ),
              TextField(
                controller: _depende,
                maxLength: 200,
                decoration: const InputDecoration(labelText: 'Espera a otro pendiente (opcional)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(Bloqueo(
              motivo: _motivo.text.trim(),
              quien: _quien.text.trim(),
              dependeDe: _depende.text.trim(),
            )),
            child: const Text('Guardar'),
          ),
        ],
      );
}

class _Propiedad extends StatelessWidget {
  const _Propiedad({required this.icono, required this.nombre, required this.valor, this.alTocar});

  final IconData icono;
  final String nombre;
  final Widget valor;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: alTocar,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 150,
              child: Row(
                children: [
                  Icon(icono, size: 17, color: esquema.onSurfaceVariant),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(nombre,
                        overflow: TextOverflow.ellipsis, style: TextStyle(color: esquema.onSurfaceVariant)),
                  ),
                ],
              ),
            ),
            Expanded(child: Align(alignment: Alignment.centerLeft, child: valor)),
          ],
        ),
      ),
    );
  }
}

/// Bloque destacado con emoji (los "callouts" de Notion).
class _Aviso extends StatelessWidget {
  const _Aviso({required this.emoji, required this.color, required this.texto, this.alCerrar});

  final String emoji;
  final Color color;
  final String texto;
  final VoidCallback? alCerrar;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: fondoSuave(context, color),
          borderRadius: BorderRadius.circular(Medidas.radio),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(texto, style: TextStyle(color: textoSobreSuave(context, color), fontWeight: FontWeight.w500)),
            ),
            if (alCerrar != null)
              IconButton(
                tooltip: 'Cerrar',
                visualDensity: VisualDensity.compact,
                onPressed: alCerrar,
                icon: Icon(Icons.close_rounded, size: 18, color: textoSobreSuave(context, color)),
              ),
          ],
        ),
      );
}

class _Checklist extends StatelessWidget {
  const _Checklist({required this.pendiente});

  final Pendiente pendiente;

  @override
  Widget build(BuildContext context) {
    final p = pendiente;
    final esquema = Theme.of(context).colorScheme;
    final avance = p.checklist.isEmpty ? 0.0 : p.pasosHechos / p.checklist.length;
    final completo = p.pasosHechos == p.checklist.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TituloSeccion(
          'Checklist',
          icono: Icons.checklist_rounded,
          trailing: Text('${(avance * 100).round()}%',
              style:
                  TextStyle(fontWeight: FontWeight.w800, color: completo ? const Color(0xFF16A34A) : esquema.primary)),
        ),
        const SizedBox(height: 10),
        TweenAnimationBuilder<double>(
          tween: Tween(end: avance),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => LinearProgressIndicator(
            value: v,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
            color: completo ? const Color(0xFF16A34A) : esquema.primary,
            backgroundColor: esquema.surfaceContainerHighest,
          ),
        ),
        const SizedBox(height: 8),
        EditorChecklist(
          pasos: p.checklist,
          alAlternar: (i) => context.read<PanelNotifier>().alternarPaso(p, i),
          alCambiar: (v) => context.read<PanelNotifier>().cambiarChecklist(p, v),
        ),
      ],
    );
  }
}

/// Hoja para elegir uno o varios locales del pendiente.
Future<void> _editarLocales(BuildContext context, Pendiente p) async {
  final notifier = context.read<PanelNotifier>();
  final opciones = notifier.panel?.configuracion.opciones.locales ?? const <String>[];
  var elegidos = [...p.locales];
  final guardar = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Locales', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('Elige uno o varios.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 16),
              SelectorLocales(
                opciones: opciones,
                elegidos: elegidos,
                alCambiar: (v) => setState(() => elegidos = v),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Guardar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  if (guardar == true) await notifier.cambiarLocales(p, elegidos);
}

class _Comentario extends StatelessWidget {
  const _Comentario({required this.autor, required this.fecha, required this.cuerpo});

  final String autor;
  final String fecha;
  final Widget cuerpo;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final personal = context.watch<PanelNotifier>().personal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AvatarPersona(nombre: autor, personal: personal, tamano: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 9, 12, 11),
              decoration: BoxDecoration(
                color: esquema.surfaceContainer,
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(14),
                  bottomLeft: Radius.circular(14),
                  bottomRight: Radius.circular(14),
                  topLeft: Radius.circular(4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(autor, style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(fecha,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.5, color: esquema.onSurfaceVariant)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  cuerpo,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Caja de comentario fija abajo, como en un chat.
class _Redactor extends StatelessWidget {
  const _Redactor({required this.controlador, required this.enviando, required this.alEnviar});

  final TextEditingController controlador;
  final bool enviando;
  final VoidCallback alEnviar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: esquema.surfaceContainerLow,
        border: Border(top: BorderSide(color: esquema.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Centrado(
          ancho: 760,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controlador,
                    maxLength: 500,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => alEnviar(),
                    decoration: InputDecoration(
                      hintText: 'Escribe un comentario… (usa @nombre para avisar)',
                      counterText: '',
                      isDense: true,
                      fillColor: esquema.surfaceContainer,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
                      enabledBorder:
                          OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide(color: esquema.primary, width: 1.4),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  tooltip: 'Enviar',
                  icon: enviando
                      ? const SizedBox(
                          width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.send_rounded, size: 20),
                  onPressed: enviando ? null : alEnviar,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
