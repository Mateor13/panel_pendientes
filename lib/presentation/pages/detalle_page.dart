import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/fechas.dart';
import '../../domain/entities/nuevo_pendiente.dart';
import '../../domain/entities/pendiente.dart';
import '../navegacion.dart';
import '../state/panel_notifier.dart';
import '../theme/tema.dart';
import '../widgets/colores.dart';
import '../widgets/comunes.dart';
import '../widgets/editor_checklist.dart';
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
    final p = estado.actual(widget.tarea);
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
                          Text(
                            p.tarea,
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                  decoration: p.estaCompletada ? TextDecoration.lineThrough : null,
                                ),
                          ),
                          const SizedBox(height: 18),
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
                          _Propiedades(pendiente: p, alFecha: () => _elegirFecha(context)),
                          if (p.notas.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            const TituloSeccion('Notas', icono: Icons.notes_rounded),
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: esquema.surfaceContainer,
                                borderRadius: BorderRadius.circular(Medidas.radio),
                              ),
                              child: TextoEnlazado(p.notas, personal: estado.personal.nombres),
                            ),
                          ],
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

/// Tabla de propiedades: ícono y nombre a la izquierda, valor a la derecha.
class _Propiedades extends StatelessWidget {
  const _Propiedades({required this.pendiente, required this.alFecha});

  final Pendiente pendiente;
  final VoidCallback alFecha;

  @override
  Widget build(BuildContext context) {
    final p = pendiente;
    final estado = context.watch<PanelNotifier>();
    final estados = estado.panel?.configuracion.opciones.estados ?? const <String>[];
    final esquema = Theme.of(context).colorScheme;
    final vacio = Text('Vacío', style: TextStyle(color: esquema.outline));
    final prioridad = colorDePrioridad(p.prioridad);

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
        _Propiedad(
          icono: Icons.people_outline_rounded,
          nombre: 'Responsables',
          valor: p.responsables.isEmpty
              ? vacio
              : Wrap(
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
        _Propiedad(
          icono: Icons.event_outlined,
          nombre: 'Fecha',
          alTocar: alFecha,
          valor: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (p.fecha == null) vacio else InsigniaFecha(pendiente: p),
              if (p.horaFin.isNotEmpty) ...[
                const SizedBox(width: 6),
                Text('hasta ${p.horaFin}', style: TextStyle(color: esquema.onSurfaceVariant, fontSize: 12)),
              ],
              const SizedBox(width: 6),
              Icon(Icons.edit_calendar_outlined, size: 16, color: esquema.outline),
            ],
          ),
        ),
        _Propiedad(
          icono: Icons.flag_outlined,
          nombre: 'Prioridad',
          valor: p.prioridad.isEmpty
              ? vacio
              : Pildora(
                  texto: p.prioridad,
                  color: prioridad == Colors.transparent ? const Color(0xFF94A3B8) : prioridad,
                  icono: Icons.flag_rounded,
                  grande: true,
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
              const SizedBox(width: 6),
              Icon(Icons.edit_outlined, size: 16, color: esquema.outline),
            ],
          ),
        ),
        if (p.etiquetas.isNotEmpty)
          _Propiedad(
            icono: Icons.sell_outlined,
            nombre: 'Etiquetas',
            valor: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final e in p.etiquetas) Pildora(texto: '#$e', color: colorDeEtiqueta(e), grande: true)],
            ),
          ),
        _Propiedad(
          icono: Icons.folder_open_outlined,
          nombre: 'Pestaña',
          valor: Text(p.hoja, style: TextStyle(color: esquema.onSurfaceVariant)),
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
  const _Aviso({required this.emoji, required this.color, required this.texto});

  final String emoji;
  final Color color;
  final String texto;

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
  // El panel solo guarda los locales que existen en la pestaña del pendiente.
  final config = notifier.panel?.configuracion;
  final opciones = config?.hojas[p.hoja]?.locales ?? config?.opciones.locales ?? const <String>[];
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
