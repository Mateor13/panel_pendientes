import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/utils/fechas.dart';
import '../../domain/entities/pendiente.dart';
import '../../domain/entities/personal.dart';
import '../../domain/usecases/pendientes_del_dia.dart';
import '../navegacion.dart';
import '../state/panel_notifier.dart';
import '../theme/tema.dart';
import '../widgets/barra_filtros.dart';
import '../widgets/colores.dart';
import '../widgets/comunes.dart';
import '../widgets/hoja_voz.dart';

/// Calendario al estilo de las apps de calendario: mes o semana con los pendientes como eventos de color,
/// y la agenda del día elegido como línea de tiempo (al lado en pantallas anchas, debajo en el teléfono).
class CalendarioPage extends StatefulWidget {
  const CalendarioPage({super.key});

  @override
  State<CalendarioPage> createState() => _CalendarioPageState();
}

class _CalendarioPageState extends State<CalendarioPage> {
  DateTime _enfocado = DateTime.now();
  DateTime _seleccionado = soloDia(DateTime.now());
  CalendarFormat _formato = CalendarFormat.month;

  static final _primerDia = DateTime(2024);
  static final _ultimoDia = DateTime(2030, 12, 31);

  void _mover(int sentido) {
    setState(() {
      _enfocado = _formato == CalendarFormat.month
          ? DateTime(_enfocado.year, _enfocado.month + sentido, 1)
          : _enfocado.add(Duration(days: 7 * sentido));
      if (_enfocado.isBefore(_primerDia)) _enfocado = _primerDia;
      if (_enfocado.isAfter(_ultimoDia)) _enfocado = _ultimoDia;
    });
  }

  /// Hoja con los pendientes de un día, con flechas para pasar al anterior o al siguiente.
  /// Al cerrarla, el calendario queda en el último día que se vio.
  Future<void> _abrirDia(DateTime dia) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => _HojaDia(
          inicial: dia,
          alCambiarDia: (d) => setState(() {
            _seleccionado = d;
            _enfocado = d;
          }),
        ),
      );

  void _irAHoy() => setState(() {
        _enfocado = DateTime.now();
        _seleccionado = soloDia(DateTime.now());
      });

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    final visibles = estado.filtrados();
    final delDia = _ordenarPorHora(pendientesDelDia(visibles, _seleccionado));
    final amplio = esAmplio(context);
    final margen = amplio ? 28.0 : 12.0;

    final calendario = Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Cabecera(
            enfocado: _enfocado,
            formato: _formato,
            alAnterior: () => _mover(-1),
            alSiguiente: () => _mover(1),
            alHoy: _irAHoy,
            alFormato: (f) => setState(() => _formato = f),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: TableCalendar<Pendiente>(
              locale: 'es_ES',
              firstDay: _primerDia,
              lastDay: _ultimoDia,
              focusedDay: _enfocado,
              calendarFormat: _formato,
              headerVisible: false,
              availableGestures: AvailableGestures.horizontalSwipe,
              availableCalendarFormats: const {CalendarFormat.month: 'Mes', CalendarFormat.week: 'Semana'},
              startingDayOfWeek: StartingDayOfWeek.monday,
              rowHeight: amplio ? (_formato == CalendarFormat.week ? 150 : 104) : 52,
              daysOfWeekHeight: 32,
              selectedDayPredicate: (d) => mismoDia(d, _seleccionado),
              eventLoader: (d) => pendientesDelDia(visibles, d),
              onDaySelected: (sel, foco) {
                setState(() {
                  _seleccionado = soloDia(sel);
                  _enfocado = foco;
                });
                // En el teléfono, con el mes a la vista la lista del día queda muy abajo: se abre el día.
                if (!amplio && _formato == CalendarFormat.month) _abrirDia(soloDia(sel));
              },
              onFormatChanged: (f) => setState(() => _formato = f),
              onPageChanged: (foco) => setState(() => _enfocado = foco),
              calendarBuilders: CalendarBuilders<Pendiente>(
                dowBuilder: (context, dia) {
                  final texto = DateFormat.E('es_ES').format(dia).replaceAll('.', '').toUpperCase();
                  final finde = dia.weekday >= DateTime.saturday;
                  return Center(
                    child: Text(
                      texto,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: finde
                                ? Theme.of(context).colorScheme.outline
                                : Theme.of(context).colorScheme.onSurfaceVariant,
                            letterSpacing: 1,
                          ),
                    ),
                  );
                },
                prioritizedBuilder: (context, dia, foco) => _Celda(
                  key: ValueKey('celda-${fechaIso(dia)}'),
                  dia: dia,
                  fueraDeMes: _formato == CalendarFormat.month && dia.month != foco.month,
                  elegido: mismoDia(dia, _seleccionado),
                  eventos: pendientesDelDia(visibles, dia),
                  personal: estado.personal,
                  conEventos: amplio,
                  maximo: _formato == CalendarFormat.week ? 6 : 3,
                ),
                markerBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );

    final agenda = _Agenda(dia: _seleccionado, pendientes: delDia);

    if (amplio) {
      return Column(
        children: [
          const BarraFiltros(),
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(margen, 4, margen, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: SingleChildScrollView(child: calendario)),
                  const SizedBox(width: 16),
                  SizedBox(width: 360, child: agenda),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        const BarraFiltros(),
        Padding(padding: EdgeInsets.fromLTRB(margen, 4, margen, 8), child: calendario),
        Expanded(child: Padding(padding: EdgeInsets.symmetric(horizontal: margen), child: agenda)),
      ],
    );
  }

  /// Primero los que tienen hora (en orden), luego los de todo el día.
  static List<Pendiente> _ordenarPorHora(List<Pendiente> lista) => [...lista]..sort((a, b) {
      if (a.hora.isEmpty && b.hora.isEmpty) return a.tarea.compareTo(b.tarea);
      if (a.hora.isEmpty) return 1;
      if (b.hora.isEmpty) return -1;
      return a.hora.compareTo(b.hora);
    });
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({
    required this.enfocado,
    required this.formato,
    required this.alAnterior,
    required this.alSiguiente,
    required this.alHoy,
    required this.alFormato,
  });

  final DateTime enfocado;
  final CalendarFormat formato;
  final VoidCallback alAnterior;
  final VoidCallback alSiguiente;
  final VoidCallback alHoy;
  final ValueChanged<CalendarFormat> alFormato;

  @override
  Widget build(BuildContext context) {
    final mes = DateFormat('MMMM', 'es_ES').format(enfocado);
    final estilo = Theme.of(context).textTheme.titleLarge;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: AnimatedSwitcher(
              duration: Medidas.duracion,
              layoutBuilder: (actual, previos) => Stack(
                alignment: Alignment.centerLeft,
                children: [...previos, if (actual != null) actual],
              ),
              transitionBuilder: (h, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0, 0.3), end: Offset.zero).animate(a),
                  child: h,
                ),
              ),
              child: Text.rich(
                key: ValueKey('${enfocado.year}-${enfocado.month}'),
                TextSpan(
                  children: [
                    TextSpan(text: mes[0].toUpperCase() + mes.substring(1), style: estilo),
                    TextSpan(
                      text: '  ${enfocado.year}',
                      style: estilo?.copyWith(
                        fontWeight: FontWeight.w400,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 14)),
            onPressed: alHoy,
            child: const Text('Hoy'),
          ),
          IconButton(tooltip: 'Anterior', icon: const Icon(Icons.chevron_left_rounded), onPressed: alAnterior),
          IconButton(tooltip: 'Siguiente', icon: const Icon(Icons.chevron_right_rounded), onPressed: alSiguiente),
          const SizedBox(width: 4),
          if (esAmplio(context))
            SegmentedButton<CalendarFormat>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: CalendarFormat.month, label: Text('Mes')),
                ButtonSegment(value: CalendarFormat.week, label: Text('Semana')),
              ],
              selected: {formato},
              onSelectionChanged: (s) => alFormato(s.first),
            )
          else
            IconButton.filledTonal(
              tooltip: formato == CalendarFormat.month ? 'Ver semana' : 'Ver mes',
              icon:
                  Icon(formato == CalendarFormat.month ? Icons.view_week_outlined : Icons.calendar_view_month_outlined),
              onPressed: () => alFormato(formato == CalendarFormat.month ? CalendarFormat.week : CalendarFormat.month),
            ),
        ],
      ),
    );
  }
}

/// Celda de un día. En pantallas anchas muestra los pendientes como "eventos" de color;
/// en el teléfono, puntos con el color de cada persona.
class _Celda extends StatelessWidget {
  const _Celda({
    super.key,
    required this.dia,
    required this.fueraDeMes,
    required this.elegido,
    required this.eventos,
    required this.personal,
    required this.conEventos,
    required this.maximo,
  });

  final DateTime dia;
  final bool fueraDeMes;
  final bool elegido;
  final List<Pendiente> eventos;
  final Personal personal;
  final bool conEventos;

  /// Cuántos eventos caben en la celda antes de mostrar "+N más".
  final int maximo;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final esHoy = mismoDia(dia, DateTime.now());
    final colorNumero = esHoy ? esquema.onPrimary : (fueraDeMes ? esquema.outline.withAlpha(140) : esquema.onSurface);

    final numero = AnimatedContainer(
      duration: Medidas.duracion,
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: esHoy ? esquema.primary : Colors.transparent,
      ),
      child: Text(
        '${dia.day}',
        style: TextStyle(
            color: colorNumero, fontWeight: esHoy || elegido ? FontWeight.w800 : FontWeight.w500, fontSize: 13),
      ),
    );

    // Se puede soltar aquí un pendiente arrastrado desde otro día.
    return DragTarget<Pendiente>(
      onWillAcceptWithDetails: (d) => d.data.fecha == null || !mismoDia(d.data.fecha!, dia),
      onAcceptWithDetails: (d) => _moverADia(context, d.data, dia),
      builder: (context, candidatos, _) {
        final encima = candidatos.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: encima
                ? esquema.primary.withAlpha(40)
                : (elegido ? esquema.primaryContainer.withAlpha(conEventos ? 110 : 170) : Colors.transparent),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: encima ? esquema.primary : (elegido ? esquema.primary.withAlpha(160) : Colors.transparent),
              width: encima ? 2 : 1.4,
            ),
          ),
          child: SizedBox.expand(
            child: conEventos
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(4, 3, 4, 3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(alignment: Alignment.topLeft, child: numero),
                        const SizedBox(height: 2),
                        Expanded(
                          child: Opacity(
                            opacity: fueraDeMes ? 0.45 : 1,
                            child: ClipRect(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final e in eventos.take(maximo)) _Evento(pendiente: e, personal: personal),
                                  if (eventos.length > maximo)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 4, top: 1),
                                      child: Text(
                                        '+${eventos.length - maximo} más',
                                        style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: esquema.onSurfaceVariant),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      numero,
                      const SizedBox(height: 2),
                      SizedBox(
                        height: 6,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (final g in eventos.map((e) => e.grupo).toSet().take(4))
                              Container(
                                width: 5,
                                height: 5,
                                margin: const EdgeInsets.symmetric(horizontal: 1),
                                decoration: BoxDecoration(color: colorDeGrupo(g, personal), shape: BoxShape.circle),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

/// Píldora de evento dentro de la celda (como en Google Calendar).
class _Evento extends StatelessWidget {
  const _Evento({required this.pendiente, required this.personal});

  final Pendiente pendiente;
  final Personal personal;

  @override
  Widget build(BuildContext context) {
    final p = pendiente;
    final color = colorDeGrupo(p.grupo, personal);
    final pildora = Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: p.estaCompletada ? fondoSuave(context, color) : color,
        borderRadius: BorderRadius.circular(5),
        child: InkWell(
          borderRadius: BorderRadius.circular(5),
          onTap: () => abrirDetalle(context, p.tarea),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            child: Text(
              [if (p.hora.isNotEmpty) p.hora, p.tarea].join(' '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: p.estaCompletada ? textoSobreSuave(context, color) : Colors.white,
                decoration: p.estaCompletada ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ),
      ),
    );
    return MouseRegion(
      cursor: SystemMouseCursors.grab,
      child: Draggable<Pendiente>(
        data: p,
        feedback: _Arrastrando(pendiente: p, personal: personal),
        childWhenDragging: Opacity(opacity: 0.35, child: pildora),
        child: pildora,
      ),
    );
  }
}

/// Agenda del día: línea de tiempo con la hora a la izquierda y un botón para agregar en ese día.
class _Agenda extends StatelessWidget {
  const _Agenda({
    required this.dia,
    required this.pendientes,
    this.arrastrable = true,
    this.alAnterior,
    this.alSiguiente,
  });

  final DateTime dia;
  final List<Pendiente> pendientes;

  /// En la hoja del día el calendario queda tapado: no se puede arrastrar a otro día.
  final bool arrastrable;
  final VoidCallback? alAnterior;
  final VoidCallback? alSiguiente;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final titulo = DateFormat("EEEE d 'de' MMMM", 'es_ES').format(dia);
    final esHoy = mismoDia(dia, DateTime.now());
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
            child: Row(
              children: [
                Container(
                  width: 44,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: esHoy ? esquema.primary : esquema.surfaceContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        DateFormat.E('es_ES').format(dia).replaceAll('.', '').toUpperCase(),
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: esHoy ? esquema.onPrimary : esquema.onSurfaceVariant),
                      ),
                      Text(
                        '${dia.day}',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: esHoy ? esquema.onPrimary : esquema.onSurface),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo[0].toUpperCase() + titulo.substring(1),
                          style: Theme.of(context).textTheme.titleSmall, overflow: TextOverflow.ellipsis),
                      Text(
                        pendientes.isEmpty
                            ? 'Día libre'
                            : '${pendientes.length} ${pendientes.length == 1 ? 'pendiente' : 'pendientes'}'
                                '${!arrastrable ? '' : ' · ${esAmplio(context) ? 'arrastra' : 'mantén pulsado y arrastra'} a otro día para moverlo'}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (alAnterior != null)
                  IconButton(
                    tooltip: 'Día anterior',
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: alAnterior,
                  ),
                if (alSiguiente != null)
                  IconButton(
                    tooltip: 'Día siguiente',
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: alSiguiente,
                  ),
                IconButton(
                  tooltip: 'Agendar por voz en este día',
                  icon: const Icon(Icons.mic_none_rounded),
                  onPressed: () => agendarPorVoz(context, dia: dia),
                ),
                IconButton.filledTonal(
                  tooltip: 'Nuevo pendiente en este día',
                  icon: const Icon(Icons.add_rounded),
                  onPressed: () => abrirFormulario(context, fecha: dia),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: AnimatedSwitcher(
              duration: Medidas.duracion,
              child: pendientes.isEmpty
                  ? const Vacio(
                      key: ValueKey('vacio'),
                      icono: Icons.event_available_rounded,
                      titulo: 'Nada para este día',
                      detalle: 'Toca + para agendar algo.',
                    )
                  : ListView.builder(
                      key: ValueKey(dia),
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
                      itemCount: pendientes.length,
                      itemBuilder: (_, i) => Aparecer(
                        retraso: i,
                        child: _ItemAgenda(pendiente: pendientes[i], arrastrable: arrastrable),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemAgenda extends StatelessWidget {
  const _ItemAgenda({required this.pendiente, this.arrastrable = true});

  final Pendiente pendiente;
  final bool arrastrable;

  @override
  Widget build(BuildContext context) {
    final p = pendiente;
    final esquema = Theme.of(context).colorScheme;
    final personal = context.watch<PanelNotifier>().personal;
    final color = colorDeGrupo(p.grupo, personal);
    final item = InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => abrirDetalle(context, p.tarea),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 52,
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    p.hora.isEmpty ? 'Todo\nel día' : p.hora,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: p.hora.isEmpty ? 10.5 : 13,
                      fontWeight: FontWeight.w700,
                      color: p.hora.isEmpty ? esquema.outline : esquema.onSurface,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
                  decoration: BoxDecoration(
                    color: fondoSuave(context, color),
                    borderRadius: BorderRadius.circular(10),
                    border: Border(left: BorderSide(color: color, width: 4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.tarea,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          decoration: p.estaCompletada ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 5,
                              runSpacing: 4,
                              children: [
                                PildoraEstado(p.estado),
                                if (p.horaFin.isNotEmpty && p.hora.isNotEmpty)
                                  Pildora(
                                      texto: '${p.hora}–${p.horaFin}',
                                      color: const Color(0xFF64748B),
                                      icono: Icons.schedule_rounded),
                                if (p.local.isNotEmpty)
                                  Pildora(texto: p.local, color: const Color(0xFF0D9488), icono: Icons.place_outlined),
                                InsigniaChecklist(pendiente: p),
                              ],
                            ),
                          ),
                          AvataresApilados(
                            nombres: p.responsables.isEmpty ? [p.grupo] : p.responsables,
                            personal: personal,
                            tamano: 22,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    // Se arrastra a otro día del calendario. En el teléfono hay que mantenerlo pulsado (para poder desplazarse).
    final feedback = _Arrastrando(pendiente: p, personal: personal);
    final mientras = Opacity(opacity: 0.35, child: item);
    if (!arrastrable) return item;
    return esAmplio(context)
        ? Draggable<Pendiente>(data: p, feedback: feedback, childWhenDragging: mientras, child: item)
        : LongPressDraggable<Pendiente>(data: p, feedback: feedback, childWhenDragging: mientras, child: item);
  }
}

/// Los pendientes de un día a pantalla casi completa (teléfono, vista de mes). Se actualiza sola si cambian
/// los pendientes o los filtros, y se puede pasar al día anterior o al siguiente.
class _HojaDia extends StatefulWidget {
  const _HojaDia({required this.inicial, required this.alCambiarDia});

  final DateTime inicial;
  final ValueChanged<DateTime> alCambiarDia;

  @override
  State<_HojaDia> createState() => _HojaDiaState();
}

class _HojaDiaState extends State<_HojaDia> {
  late DateTime _dia = widget.inicial;

  void _mover(int dias) {
    setState(() => _dia = soloDia(_dia.add(Duration(days: dias, hours: 12))));
    widget.alCambiarDia(_dia);
  }

  @override
  Widget build(BuildContext context) {
    final visibles = context.watch<PanelNotifier>().filtrados();
    final pendientes = _CalendarioPageState._ordenarPorHora(pendientesDelDia(visibles, _dia));
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.78,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        child: _Agenda(
          dia: _dia,
          pendientes: pendientes,
          arrastrable: false,
          alAnterior: () => _mover(-1),
          alSiguiente: () => _mover(1),
        ),
      ),
    );
  }
}

/// Lo que se ve bajo el dedo o el ratón mientras se arrastra un pendiente.
class _Arrastrando extends StatelessWidget {
  const _Arrastrando({required this.pendiente, required this.personal});

  final Pendiente pendiente;
  final Personal personal;

  @override
  Widget build(BuildContext context) {
    final color = colorDeGrupo(pendiente.grupo, personal);
    return Transform.rotate(
      angle: -0.03,
      child: Material(
        color: color,
        elevation: 10,
        shadowColor: Colors.black54,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.event_repeat_rounded, size: 16, color: Colors.white),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    pendiente.tarea,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cambia la fecha de [p] a [dia] y ofrece deshacerlo.
Future<void> _moverADia(BuildContext context, Pendiente p, DateTime diaCalendario) async {
  final dia = soloDia(diaCalendario); // el calendario entrega los días en UTC
  final notifier = context.read<PanelNotifier>();
  final mensajero = ScaffoldMessenger.of(context);
  final anterior = p.fecha;
  await notifier.reprogramar(p, dia);
  mensajero.hideCurrentSnackBar();
  const colorAccion = Color(0xFFA5B4FC);
  mensajero.showSnackBar(SnackBar(
    content: Row(
      children: [
        Expanded(
          child: Text('«${p.tarea}» → ${fechaAmigable(dia)}', maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
        if (anterior != null)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: colorAccion),
            onPressed: () {
              mensajero.hideCurrentSnackBar();
              notifier.reprogramar(notifier.actual(p.tarea) ?? p, anterior);
            },
            child: const Text('Deshacer'),
          ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: colorAccion),
          onPressed: mensajero.hideCurrentSnackBar,
          child: const Text('Aceptar'),
        ),
      ],
    ),
  ));
}
