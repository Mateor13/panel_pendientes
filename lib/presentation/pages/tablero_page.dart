import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/nuevo_pendiente.dart';
import '../../domain/entities/pendiente.dart';
import '../../domain/entities/persona.dart';
import '../../domain/entities/personal.dart';
import '../navegacion.dart';
import '../state/ajustes_notifier.dart';
import '../state/panel_notifier.dart';
import '../theme/tema.dart';
import '../widgets/barra_filtros.dart';
import '../widgets/colores.dart';
import '../widgets/comunes.dart';

/// En teléfonos las columnas son demasiado angostas para arrastrar con el dedo:
/// se ve una columna a la vez y las tarjetas se mueven con un botón.
bool _modoTactil(BuildContext context) => MediaQuery.sizeOf(context).width < 700;

/// Tablero al estilo Trello: columnas por estado (o por persona), tarjetas que se arrastran
/// a otra columna y alta rápida de tarjetas al pie de cada columna.
class TableroPage extends StatefulWidget {
  const TableroPage({super.key});

  @override
  State<TableroPage> createState() => _TableroPageState();
}

class _TableroPageState extends State<TableroPage> {
  final _paginas = PageController(viewportFraction: 0.92);
  int _pagina = 0;

  // Desplazamiento automático al arrastrar una tarjeta cerca del borde izquierdo o derecho.
  final _horizontal = ScrollController();
  final _zona = GlobalKey();
  Timer? _auto;
  double _velocidad = 0;

  @override
  void dispose() {
    _auto?.cancel();
    _paginas.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  /// Posición (global) de la tarjeta que se arrastra; null cuando se suelta.
  void _arrastrando(Offset? posicion) {
    final caja = _zona.currentContext?.findRenderObject() as RenderBox?;
    if (posicion == null || caja == null) {
      _velocidad = 0;
    } else {
      const borde = 110.0;
      final x = caja.globalToLocal(posicion).dx, w = caja.size.width;
      _velocidad = x < borde
          ? -(borde - x) / borde
          : x > w - borde
              ? (x - (w - borde)) / borde
              : 0;
      _velocidad = _velocidad.clamp(-1.0, 1.0);
    }
    if (_velocidad == 0) {
      _auto?.cancel();
      _auto = null;
      return;
    }
    _auto ??= Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (!_horizontal.hasClients) return;
      final p = _horizontal.position;
      final destino = (p.pixels + _velocidad * 22).clamp(p.minScrollExtent, p.maxScrollExtent);
      if (destino != p.pixels) _horizontal.jumpTo(destino);
    });
  }

  void _irA(int i) {
    setState(() => _pagina = i);
    if (_paginas.hasClients) {
      _paginas.animateToPage(i, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    final estados = estado.panel?.configuracion.opciones.estados ?? const <String>[];
    final porPersona = estado.columnasPorPersona;
    final visibles = estado.filtrados(ignorarEstado: !porPersona);
    final columnas = porPersona ? [...estado.personal.nombres, Personal.compartidas] : estados;
    final amplio = esAmplio(context);
    final tactil = _modoTactil(context);
    final esquema = Theme.of(context).colorScheme;
    if (_pagina >= columnas.length && columnas.isNotEmpty) _pagina = columnas.length - 1;

    List<Pendiente> de(String c) => visibles.where((p) => porPersona ? p.grupo == c : p.estado == c).toList();

    // Tras mover una tarjeta en el teléfono, se puede saltar a la columna de destino.
    void alMovida(String nuevoEstado) {
      final i = columnas.indexOf(nuevoEstado);
      if (!porPersona && i >= 0) _irA(i);
    }

    return Column(
      children: [
        BarraFiltros(ocultarEstado: !porPersona),
        Padding(
          padding: EdgeInsets.fromLTRB(amplio ? 28 : 12, 2, amplio ? 28 : 12, 8),
          child: Row(
            children: [
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                      value: false, icon: Icon(Icons.view_week_outlined, size: 18), label: Text('Por estado')),
                  ButtonSegment(
                      value: true, icon: Icon(Icons.people_outline_rounded, size: 18), label: Text('Por persona')),
                ],
                selected: {porPersona},
                onSelectionChanged: (v) {
                  context.read<PanelNotifier>().cambiarColumnas(porPersona: v.first);
                  _irA(0);
                },
              ),
              const Spacer(),
              if (!porPersona && amplio)
                Text(
                  'Arrastra una tarjeta a otra columna para cambiar su estado',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
                ),
            ],
          ),
        ),
        if (tactil && columnas.isNotEmpty)
          _SelectorColumnas(
            columnas: columnas,
            cantidades: [for (final c in columnas) de(c).length],
            porPersona: porPersona,
            elegida: _pagina,
            alElegir: _irA,
          ),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  esquema.primary.withAlpha(18),
                  esquema.tertiary.withAlpha(14),
                ],
              ),
            ),
            child: columnas.isEmpty
                ? const Vacio(icono: Icons.view_kanban_outlined, titulo: 'El panel no tiene estados configurados')
                : tactil
                    ? PageView.builder(
                        controller: _paginas,
                        itemCount: columnas.length,
                        onPageChanged: (i) => setState(() => _pagina = i),
                        itemBuilder: (_, i) => Padding(
                          padding: const EdgeInsets.fromLTRB(0, 10, 0, 88),
                          child: _Columna(
                            titulo: columnas[i],
                            ancho: null,
                            porPersona: porPersona,
                            aceptaSoltar: false,
                            tactil: true,
                            alMovida: alMovida,
                            pendientes: de(columnas[i]),
                          ),
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, caja) {
                          // En pantallas anchas las columnas se reparten el espacio; si no caben, se desplazan.
                          final ancho = amplio
                              ? math.max(280.0, math.min(340.0, (caja.maxWidth - 56) / columnas.length - 12))
                              : 290.0;
                          return Scrollbar(
                            key: _zona,
                            controller: _horizontal,
                            child: ListView(
                              controller: _horizontal,
                              scrollDirection: Axis.horizontal,
                              padding: EdgeInsets.fromLTRB(amplio ? 22 : 8, 12, amplio ? 22 : 8, 12),
                              children: [
                                for (var i = 0; i < columnas.length; i++)
                                  Aparecer(
                                    retraso: i,
                                    child: _Columna(
                                      titulo: columnas[i],
                                      ancho: ancho,
                                      porPersona: porPersona,
                                      // Por persona no se puede soltar: cambiar de columna sería cambiar de responsable.
                                      aceptaSoltar: !porPersona,
                                      tactil: false,
                                      alMovida: alMovida,
                                      alArrastrar: _arrastrando,
                                      pendientes: de(columnas[i]),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ),
      ],
    );
  }
}

/// Pestañas con las columnas (color, nombre y cantidad) para saltar entre ellas en el teléfono.
class _SelectorColumnas extends StatelessWidget {
  const _SelectorColumnas({
    required this.columnas,
    required this.cantidades,
    required this.porPersona,
    required this.elegida,
    required this.alElegir,
  });

  final List<String> columnas;
  final List<int> cantidades;
  final bool porPersona;
  final int elegida;
  final ValueChanged<int> alElegir;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final personal = context.watch<PanelNotifier>().personal;
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        itemCount: columnas.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final c = columnas[i];
          final color = porPersona ? colorDeGrupo(c, personal) : colorDeEstado(c);
          final si = i == elegida;
          return AnimatedContainer(
            duration: Medidas.duracion,
            decoration: BoxDecoration(
              color: si ? fondoSuave(context, color) : esquema.surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: si ? color : esquema.outlineVariant, width: si ? 1.6 : 1),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => alElegir(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text(c,
                        style: TextStyle(
                          fontWeight: si ? FontWeight.w800 : FontWeight.w500,
                          color: si ? textoSobreSuave(context, color) : esquema.onSurface,
                        )),
                    const SizedBox(width: 6),
                    Text('${cantidades[i]}',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: esquema.onSurfaceVariant)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Hoja "Mover a…": elige el estado nuevo de la tarjeta con un toque.
Future<void> _mostrarMover(BuildContext context, Pendiente p, ValueChanged<String>? alMovida) async {
  final notifier = context.read<PanelNotifier>();
  final estados = notifier.panel?.configuracion.opciones.estados ?? const <String>[];
  final mensajero = ScaffoldMessenger.of(context);
  final elegido = await showModalBottomSheet<String>(
    context: context,
    builder: (context) {
      final esquema = Theme.of(context).colorScheme;
      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
              child: Text('Mover a…', style: Theme.of(context).textTheme.titleMedium),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Text(p.tarea,
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: esquema.onSurfaceVariant)),
            ),
            for (final e in estados)
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                leading: Icon(iconoDeEstado(e), color: colorDeEstado(e)),
                title: Align(alignment: Alignment.centerLeft, child: PildoraEstado(e, grande: true)),
                trailing: e == p.estado
                    ? Text('Actual', style: TextStyle(color: esquema.onSurfaceVariant, fontSize: 12))
                    : const Icon(Icons.arrow_forward_rounded, size: 18),
                enabled: e != p.estado,
                onTap: () => Navigator.of(context).pop(e),
              ),
            const Divider(height: 16),
            ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              leading: const Icon(Icons.open_in_new_rounded),
              title: const Text('Abrir detalle'),
              onTap: () => Navigator.of(context).pop(''),
            ),
          ],
        ),
      );
    },
  );
  if (elegido == null || !context.mounted) return;
  if (elegido.isEmpty) {
    abrirDetalle(context, p.tarea);
    return;
  }
  await notifier.cambiarEstado(p, elegido);
  mensajero.showSnackBar(SnackBar(
    content: Text('Movida a $elegido'),
    action: alMovida == null ? null : SnackBarAction(label: 'Ver', onPressed: () => alMovida(elegido)),
  ));
}

class _Columna extends StatelessWidget {
  const _Columna({
    required this.titulo,
    required this.pendientes,
    required this.aceptaSoltar,
    required this.porPersona,
    required this.ancho,
    required this.tactil,
    required this.alMovida,
    this.alArrastrar,
  });

  final String titulo;
  final List<Pendiente> pendientes;
  final bool aceptaSoltar;
  final bool porPersona;

  /// null = ocupa todo el ancho disponible (una columna por pantalla en el teléfono).
  final double? ancho;
  final bool tactil;
  final ValueChanged<String> alMovida;

  /// Posición de la tarjeta mientras se arrastra (null al soltarla).
  final ValueChanged<Offset?>? alArrastrar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final personal = context.watch<PanelNotifier>().personal;
    final color = porPersona ? colorDeGrupo(titulo, personal) : colorDeEstado(titulo);
    final puedeAgregar = !(porPersona && titulo == Personal.compartidas);
    return DragTarget<Pendiente>(
      onWillAcceptWithDetails: (d) => aceptaSoltar && d.data.estado != titulo,
      onAcceptWithDetails: (d) => context.read<PanelNotifier>().cambiarEstado(d.data, titulo),
      builder: (context, candidatos, _) {
        final encima = candidatos.isNotEmpty;
        return AnimatedContainer(
          duration: Medidas.duracion,
          curve: Curves.easeOut,
          width: ancho,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: encima ? Color.alphaBlend(color.withAlpha(36), esquema.surfaceContainer) : esquema.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: encima ? color : esquema.outlineVariant, width: encima ? 2 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 4,
                margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 10, 8),
                child: Row(
                  children: [
                    if (porPersona && titulo != Personal.compartidas) ...[
                      AvatarPersona(nombre: titulo, personal: personal, tamano: 22),
                      const SizedBox(width: 8),
                    ] else ...[
                      Icon(porPersona ? Icons.people_alt_rounded : iconoDeEstado(titulo), size: 18, color: color),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(titulo,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration:
                          BoxDecoration(color: fondoSuave(context, color), borderRadius: BorderRadius.circular(10)),
                      child: Text('${pendientes.length}',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 12, color: textoSobreSuave(context, color))),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: pendientes.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            aceptaSoltar ? 'Suelta aquí una tarjeta' : 'Sin pendientes',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: esquema.onSurfaceVariant),
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
                        itemCount: pendientes.length,
                        itemBuilder: (_, i) => _Tarjeta(
                          pendiente: pendientes[i],
                          ancho: ancho == null ? null : ancho! - 16,
                          tactil: tactil,
                          alMovida: alMovida,
                          alArrastrar: alArrastrar,
                        ),
                      ),
              ),
              if (puedeAgregar) _AltaRapida(columna: titulo, porPersona: porPersona),
            ],
          ),
        );
      },
    );
  }
}

/// Tarjeta del tablero: etiqueta de prioridad arriba, título, insignias y responsables.
class _Tarjeta extends StatefulWidget {
  const _Tarjeta({
    required this.pendiente,
    required this.ancho,
    required this.tactil,
    required this.alMovida,
    this.alArrastrar,
  });

  final Pendiente pendiente;
  final double? ancho;

  /// En el teléfono no se arrastra: se mueve con el botón o manteniendo pulsada la tarjeta.
  final bool tactil;
  final ValueChanged<String> alMovida;
  final ValueChanged<Offset?>? alArrastrar;

  @override
  State<_Tarjeta> createState() => _TarjetaState();
}

class _TarjetaState extends State<_Tarjeta> {
  bool _encima = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.pendiente;
    final esquema = Theme.of(context).colorScheme;
    final personal = context.watch<PanelNotifier>().personal;
    final prioridad = colorDePrioridad(p.prioridad);

    Widget tarjeta({bool flotando = false}) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: widget.ancho,
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: esquema.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _encima && !flotando ? esquema.primary.withAlpha(140) : esquema.outlineVariant),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(flotando ? 50 : (_encima ? 22 : 8)),
                blurRadius: flotando ? 24 : (_encima ? 12 : 3),
                offset: Offset(0, flotando ? 10 : (_encima ? 4 : 1)),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => abrirDetalle(context, p.tarea),
              onLongPress: widget.tactil ? () => _mostrarMover(context, p, widget.alMovida) : null,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (prioridad != Colors.transparent || p.etiquetas.isNotEmpty) ...[
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          if (prioridad != Colors.transparent)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(color: prioridad, borderRadius: BorderRadius.circular(4)),
                              child: Text(p.prioridad,
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
                            ),
                          for (final e in p.etiquetas.take(3)) Pildora(texto: '#$e', color: colorDeEtiqueta(e)),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            p.tarea,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                              decoration: p.estaCompletada ? TextDecoration.lineThrough : null,
                            ),
                          ),
                        ),
                        if (widget.tactil)
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: IconButton.filledTonal(
                              tooltip: 'Mover',
                              visualDensity: VisualDensity.compact,
                              iconSize: 18,
                              icon: const Icon(Icons.swap_horiz_rounded),
                              onPressed: () => _mostrarMover(context, p, widget.alMovida),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              InsigniaFecha(pendiente: p),
                              InsigniaChecklist(pendiente: p),
                              if (p.comentarios.isNotEmpty)
                                Contador(icono: Icons.chat_bubble_outline_rounded, valor: p.comentarios.length),
                              if (p.notas.isNotEmpty)
                                Icon(Icons.notes_rounded, size: 14, color: esquema.onSurfaceVariant),
                              if (p.local.isNotEmpty)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.place_outlined, size: 13, color: esquema.onSurfaceVariant),
                                    const SizedBox(width: 2),
                                    Text(p.local, style: TextStyle(fontSize: 11.5, color: esquema.onSurfaceVariant)),
                                  ],
                                ),
                            ],
                          ),
                        ),
                        AvataresApilados(
                          nombres: p.responsables.isEmpty ? [p.grupo] : p.responsables,
                          personal: personal,
                          tamano: 24,
                        ),
                      ],
                    ),
                    if (p.checklist.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: p.pasosHechos / p.checklist.length,
                        minHeight: 4,
                        borderRadius: BorderRadius.circular(4),
                        color: p.pasosHechos == p.checklist.length ? const Color(0xFF16A34A) : esquema.primary,
                        backgroundColor: esquema.surfaceContainerHighest,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );

    final flotante = Transform.rotate(
      angle: 0.035,
      child: Material(color: Colors.transparent, child: tarjeta(flotando: true)),
    );
    final mientras = Opacity(opacity: 0.35, child: tarjeta());
    final contenido = MouseRegion(
      cursor: SystemMouseCursors.grab,
      onEnter: (_) => setState(() => _encima = true),
      onExit: (_) => setState(() => _encima = false),
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 150),
        offset: _encima ? const Offset(0, -0.015) : Offset.zero,
        child: tarjeta(),
      ),
    );

    if (widget.tactil) return tarjeta();

    // Con ratón se arrastra al instante; en pantallas táctiles hay que mantener pulsado (para poder desplazarse).
    return esAmplio(context)
        ? Draggable<Pendiente>(
            data: p,
            feedback: flotante,
            childWhenDragging: mientras,
            onDragUpdate: (d) => widget.alArrastrar?.call(d.globalPosition),
            onDragEnd: (_) => widget.alArrastrar?.call(null),
            child: contenido,
          )
        : LongPressDraggable<Pendiente>(
            data: p,
            feedback: flotante,
            childWhenDragging: mientras,
            onDragUpdate: (d) => widget.alArrastrar?.call(d.globalPosition),
            onDragEnd: (_) => widget.alArrastrar?.call(null),
            child: contenido,
          );
  }
}

/// "+ Añadir tarjeta" al pie de la columna: escribe el título y Enter.
class _AltaRapida extends StatefulWidget {
  const _AltaRapida({required this.columna, required this.porPersona});

  final String columna;
  final bool porPersona;

  @override
  State<_AltaRapida> createState() => _AltaRapidaState();
}

class _AltaRapidaState extends State<_AltaRapida> {
  final _texto = TextEditingController();
  final _foco = FocusNode();
  bool _abierta = false;
  bool _guardando = false;

  @override
  void dispose() {
    _texto.dispose();
    _foco.dispose();
    super.dispose();
  }

  Future<void> _crear() async {
    final tarea = _texto.text.trim();
    if (tarea.isEmpty) {
      setState(() => _abierta = false);
      return;
    }
    final notifier = context.read<PanelNotifier>();
    final op = notifier.panel?.configuracion.opciones;
    if (op == null || op.estados.isEmpty || op.prioridades.isEmpty) return;
    final yo = context.read<AjustesNotifier>().yo ?? notifier.personal.personas.first;
    final mensajero = ScaffoldMessenger.of(context);
    setState(() => _guardando = true);
    final ok = await notifier.agregar(NuevoPendiente(
      tarea: tarea,
      estado: widget.porPersona ? op.estados.first : widget.columna,
      prioridad: op.prioridades.contains('Medio') ? 'Medio' : op.prioridades.first,
      responsables: widget.porPersona ? [Persona(widget.columna)] : [yo],
    ));
    if (!mounted) return;
    setState(() => _guardando = false);
    if (ok) {
      _texto.clear();
      _foco.requestFocus();
      mensajero.showSnackBar(SnackBar(content: Text('«$tarea» agregada a ${widget.columna}')));
    } else {
      mensajero.showSnackBar(SnackBar(content: Text(notifier.error ?? 'No se pudo crear.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return AnimatedSize(
      duration: Medidas.duracion,
      curve: Curves.easeOut,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        child: !_abierta
            ? TextButton.icon(
                style: TextButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  foregroundColor: esquema.onSurfaceVariant,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                ),
                onPressed: () {
                  setState(() => _abierta = true);
                  _foco.requestFocus();
                },
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Añadir tarjeta'),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _texto,
                    focusNode: _foco,
                    enabled: !_guardando,
                    maxLines: 3,
                    minLines: 2,
                    maxLength: 200,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _crear(),
                    decoration: InputDecoration(
                      hintText: 'Título de la tarjeta…',
                      counterText: '',
                      fillColor: esquema.surfaceContainerLowest,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      FilledButton(
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 38)),
                        onPressed: _guardando ? null : _crear,
                        child: Text(_guardando ? 'Creando…' : 'Añadir'),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Cancelar',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() {
                          _abierta = false;
                          _texto.clear();
                        }),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
