import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/utils/fechas.dart';
import '../../domain/entities/pendiente.dart';
import '../../domain/usecases/pendientes_del_dia.dart';
import '../state/panel_notifier.dart';
import '../widgets/colores.dart';
import '../widgets/filtro_persona_chips.dart';
import '../widgets/pendiente_tile.dart';
import 'detalle_page.dart';

class CalendarioPage extends StatefulWidget {
  const CalendarioPage({super.key});

  @override
  State<CalendarioPage> createState() => _CalendarioPageState();
}

class _CalendarioPageState extends State<CalendarioPage> {
  DateTime _enfocado = DateTime.now();
  DateTime _seleccionado = soloDia(DateTime.now());
  CalendarFormat _formato = CalendarFormat.month;

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    final visibles = estado.visibles;
    final delDia = pendientesDelDia(visibles, _seleccionado);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Align(alignment: Alignment.centerLeft, child: FiltroPersonaChips()),
        ),
        TableCalendar<Pendiente>(
          locale: 'es_ES',
          firstDay: DateTime(2024),
          lastDay: DateTime(2030),
          focusedDay: _enfocado,
          calendarFormat: _formato,
          availableCalendarFormats: const {CalendarFormat.month: 'Mes', CalendarFormat.week: 'Semana'},
          startingDayOfWeek: StartingDayOfWeek.monday,
          selectedDayPredicate: (d) => mismoDia(d, _seleccionado),
          eventLoader: (d) => pendientesDelDia(visibles, d),
          onDaySelected: (sel, foco) => setState(() {
            _seleccionado = soloDia(sel);
            _enfocado = foco;
          }),
          onFormatChanged: (f) => setState(() => _formato = f),
          onPageChanged: (foco) => _enfocado = foco,
          calendarBuilders: CalendarBuilders<Pendiente>(
            markerBuilder: (context, dia, eventos) {
              if (eventos.isEmpty) return null;
              final grupos = eventos.map((e) => e.grupo).toSet();
              return Positioned(
                bottom: 2,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final g in grupos)
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(color: colorDeGrupo(g, estado.personal), shape: BoxShape.circle),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: delDia.isEmpty
              ? const Center(child: Text('Nada para este día'))
              : ListView(
                  children: [
                    for (final p in delDia)
                      PendienteTile(
                        pendiente: p,
                        mostrarFecha: false,
                        onTap: () => Navigator.of(context)
                            .push(MaterialPageRoute<void>(builder: (_) => DetallePage(tarea: p.tarea))),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
