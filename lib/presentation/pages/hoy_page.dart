import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/pendiente.dart';
import '../../domain/usecases/calcular_resumen_hoy.dart';
import '../state/panel_notifier.dart';
import '../widgets/filtro_persona_chips.dart';
import '../widgets/pendiente_tile.dart';
import 'detalle_page.dart';

/// Lo urgente del día, la semana en cifras y la carga de cada persona.
class HoyPage extends StatelessWidget {
  const HoyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    final r = estado.resumenHoy;
    return ListView(
      padding: const EdgeInsets.only(bottom: 88),
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Align(alignment: Alignment.centerLeft, child: FiltroPersonaChips()),
        ),
        _Seccion(titulo: 'Vencidos', lista: r.vencidos, color: Theme.of(context).colorScheme.error),
        _Seccion(titulo: 'Para hoy', lista: r.paraHoy, color: Theme.of(context).colorScheme.primary),
        _Seccion(titulo: 'Listos para retomar', lista: r.paraRetomar, color: Colors.green),
        _Seccion(titulo: 'Prioridad alta sin fecha', lista: r.altaSinFecha, color: Colors.orange),
        _Seccion(
          titulo: 'Sin movimiento hace ${Pendiente.diasParaEstancada}+ días',
          lista: r.estancados,
          color: Colors.orange,
        ),
        if (r.sinUrgencias)
          const Padding(padding: EdgeInsets.all(16), child: Text('Nada urgente por ahora. 🎉')),
        const Divider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text('Semana', style: Theme.of(context).textTheme.titleSmall),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              _Cifra(r.completadosSemana, 'Completados (7 días)', Colors.green),
              _Cifra(r.abiertos, 'Abiertos', null),
              _Cifra(r.atrasados, 'Atrasados', r.atrasados > 0 ? Theme.of(context).colorScheme.error : null),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text('Carga por persona', style: Theme.of(context).textTheme.titleSmall),
        ),
        for (final e in r.cargaPorPersona.entries) _FilaCarga(nombre: e.key, abiertos: e.value),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Text('Verde hasta 5 abiertos, ámbar hasta 10, rojo más de 10.', style: TextStyle(fontSize: 12)),
        ),
      ],
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion({required this.titulo, required this.lista, required this.color});

  final String titulo;
  final List<Pendiente> lista;
  final Color color;

  static const _maximo = 8;

  @override
  Widget build(BuildContext context) {
    if (lista.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Text('$titulo · ${lista.length}',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(color: color, fontWeight: FontWeight.w700)),
        ),
        for (final p in lista.take(_maximo))
          PendienteTile(
            pendiente: p,
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => DetallePage(tarea: p.tarea))),
          ),
        if (lista.length > _maximo)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Text('… y ${lista.length - _maximo} más'),
          ),
      ],
    );
  }
}

class _Cifra extends StatelessWidget {
  const _Cifra(this.valor, this.etiqueta, this.color);

  final int valor;
  final String etiqueta;
  final Color? color;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$valor', style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: color)),
                Text(etiqueta, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      );
}

class _FilaCarga extends StatelessWidget {
  const _FilaCarga({required this.nombre, required this.abiertos});

  final String nombre;
  final int abiertos;

  @override
  Widget build(BuildContext context) {
    final color = switch (nivelDeCarga(abiertos)) {
      NivelCarga.ligera => Colors.green,
      NivelCarga.media => Colors.orange,
      NivelCarga.alta => Colors.red,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 80, child: Text(nombre)),
          Expanded(
            child: LinearProgressIndicator(
              value: (abiertos / 12).clamp(0.03, 1.0),
              color: color,
              backgroundColor: color.withAlpha(38),
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          SizedBox(width: 32, child: Text('$abiertos', textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}
