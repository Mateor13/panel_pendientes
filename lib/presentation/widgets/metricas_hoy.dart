import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/usecases/calcular_metricas.dart';
import '../theme/tema.dart';
import 'colores.dart';
import 'comunes.dart';

const _rojo = Color(0xFFDC2626);
const _ambar = Color(0xFFD97706);
const _verde = Color(0xFF16A34A);
const _gris = Color(0xFF64748B);
const _azul = Color(0xFF2563EB);

/// Cifras clave en mosaicos: cada una con su ícono y nombre (nunca solo color).
class MosaicoCifras extends StatelessWidget {
  const MosaicoCifras({super.key, required this.m, required this.completadosSemana});

  final Metricas m;
  final int completadosSemana;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final cifras = <_Dato>[
      _Dato('Abiertos', m.abiertos, Icons.inbox_rounded, esquema.primary),
      _Dato('Vencidos', m.vencidos, Icons.warning_amber_rounded, m.vencidos > 0 ? _rojo : _gris),
      _Dato('Para hoy', m.paraHoy, Icons.today_rounded, m.paraHoy > 0 ? _ambar : _gris),
      _Dato('Próx. 7 días', m.proximos7, Icons.date_range_rounded, _azul),
      _Dato('Hechos (7 días)', completadosSemana, Icons.check_circle_rounded, _verde),
      _Dato('Bloqueados', m.bloqueados, Icons.block_rounded, m.bloqueados > 0 ? _rojo : _gris),
      _Dato('Sin responsable', m.sinResponsable, Icons.person_off_outlined, m.sinResponsable > 0 ? _ambar : _gris),
      _Dato('Sin fecha', m.sinFecha, Icons.event_busy_outlined, _gris),
    ];
    return LayoutBuilder(
      builder: (context, caja) {
        final columnas = caja.maxWidth >= 640 ? 4 : 2;
        const hueco = 10.0;
        final ancho = (caja.maxWidth - hueco * (columnas - 1)) / columnas;
        return Wrap(
          spacing: hueco,
          runSpacing: hueco,
          children: [for (final c in cifras) SizedBox(width: ancho, child: _Mosaico(dato: c))],
        );
      },
    );
  }
}

class _Dato {
  const _Dato(this.nombre, this.valor, this.icono, this.color);

  final String nombre;
  final int valor;
  final IconData icono;
  final Color color;
}

class _Mosaico extends StatelessWidget {
  const _Mosaico({required this.dato});

  final _Dato dato;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration:
                  BoxDecoration(color: fondoSuave(context, dato.color), borderRadius: BorderRadius.circular(10)),
              child: Icon(dato.icono, color: dato.color, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: dato.valor.toDouble()),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => Text(
                      '${v.round()}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.1),
                    ),
                  ),
                  Text(
                    dato.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta con título de sección y contenido.
class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.titulo, required this.icono, required this.child, this.trailing});

  final String titulo;
  final IconData icono;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TituloSeccion(titulo, icono: icono, trailing: trailing),
              const SizedBox(height: 14),
              child,
            ],
          ),
        ),
      );
}

/// Barra apilada de estados (todos los pendientes) + leyenda con ícono, nombre y cantidad,
/// y debajo cumplimiento y atraso.
class TarjetaEstados extends StatelessWidget {
  const TarjetaEstados({super.key, required this.m});

  final Metricas m;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final total = m.porEstado.values.fold<int>(0, (a, b) => a + b);
    return _Tarjeta(
      titulo: 'Estado del panel',
      icono: Icons.donut_large_rounded,
      trailing: Text('$total en total', style: TextStyle(color: esquema.onSurfaceVariant, fontSize: 12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (total == 0)
            Text('Sin pendientes.', style: TextStyle(color: esquema.onSurfaceVariant))
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                height: 14,
                child: Row(
                  children: [
                    for (final (i, e) in m.porEstado.entries.indexed) ...[
                      if (i > 0) const SizedBox(width: 2), // separación de 2px entre segmentos
                      Expanded(
                        flex: e.value,
                        child: Tooltip(
                          message: '${e.key}: ${e.value} (${(100 * e.value / total).round()}%)',
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: const Duration(milliseconds: 700),
                            curve: Curves.easeOutCubic,
                            builder: (context, t, _) => FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: t,
                              child: Container(color: colorDeEstado(e.key == 'Sin estado' ? '' : e.key)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 8,
              children: [
                for (final e in m.porEstado.entries)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(iconoDeEstado(e.key == 'Sin estado' ? '' : e.key),
                          size: 15, color: colorDeEstado(e.key == 'Sin estado' ? '' : e.key)),
                      const SizedBox(width: 5),
                      Text(e.key, style: const TextStyle(fontSize: 12.5)),
                      const SizedBox(width: 4),
                      Text('${e.value}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                    ],
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          _Proporcion(
            nombre: 'Cumplimiento',
            detalle: '${m.completados} de ${m.total} completados',
            valor: m.cumplimiento,
            color: _verde,
            icono: Icons.verified_rounded,
          ),
          const SizedBox(height: 12),
          _Proporcion(
            nombre: 'Atraso',
            detalle: '${m.vencidos} de ${m.abiertos - m.sinFecha} abiertos con fecha',
            valor: m.atraso,
            color: m.atraso > 0.25 ? _rojo : (m.atraso > 0 ? _ambar : _verde),
            icono: Icons.schedule_rounded,
          ),
          if (m.pasos > 0) ...[
            const SizedBox(height: 12),
            _Proporcion(
              nombre: 'Pasos de checklist',
              detalle: '${m.pasosHechos} de ${m.pasos} hechos',
              valor: m.pasosHechos / m.pasos,
              color: esquema.primary,
              icono: Icons.checklist_rounded,
            ),
          ],
          if (m.diasPromedioSinCambio != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.history_rounded, size: 16, color: esquema.onSurfaceVariant),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Los abiertos llevan en promedio ${m.diasPromedioSinCambio!.toStringAsFixed(1)} días sin cambios'
                    '${m.estancados > 0 ? ' · ${m.estancados} estancados' : ''}',
                    style: TextStyle(color: esquema.onSurfaceVariant, fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Proporcion extends StatelessWidget {
  const _Proporcion({
    required this.nombre,
    required this.detalle,
    required this.valor,
    required this.color,
    required this.icono,
  });

  final String nombre;
  final String detalle;
  final double valor;
  final Color color;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icono, size: 16, color: color),
            const SizedBox(width: 6),
            Text(nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(detalle,
                  overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: esquema.onSurfaceVariant)),
            ),
            Text('${(valor * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: valor.clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => LinearProgressIndicator(
            value: v,
            minHeight: 6,
            borderRadius: BorderRadius.circular(4),
            color: color,
            backgroundColor: esquema.surfaceContainerHighest,
          ),
        ),
      ],
    );
  }
}

/// Columnas con los pendientes abiertos de cada uno de los próximos 7 días.
class TarjetaSemana extends StatelessWidget {
  const TarjetaSemana({super.key, required this.m});

  final Metricas m;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final hoy = DateTime.now();
    final maximo = m.porDia.fold<int>(1, (a, b) => b > a ? b : a);
    const alto = 90.0;
    return _Tarjeta(
      titulo: 'Hoy y próximos 7 días',
      icono: Icons.bar_chart_rounded,
      trailing: Text('${m.porDia.fold<int>(0, (a, b) => a + b)} agendados',
          style: TextStyle(color: esquema.onSurfaceVariant, fontSize: 12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < m.porDia.length; i++)
            Expanded(
              child: Tooltip(
                message: '${DateFormat("EEEE d", 'es_ES').format(hoy.add(Duration(days: i)))}: '
                    '${m.porDia[i]} ${m.porDia[i] == 1 ? 'pendiente' : 'pendientes'}',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    children: [
                      Text(m.porDia[i] == 0 ? '' : '${m.porDia[i]}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: m.porDia[i] / maximo),
                        duration: Duration(milliseconds: 500 + 60 * i),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => Container(
                          height: m.porDia[i] == 0 ? 3 : 6 + (alto - 6) * v,
                          decoration: BoxDecoration(
                            color: m.porDia[i] == 0
                                ? esquema.surfaceContainerHighest
                                : (i == 0 ? esquema.primary : esquema.primary.withAlpha(150)),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        i == 0 ? 'Hoy' : DateFormat.E('es_ES').format(hoy.add(Duration(days: i))).replaceAll('.', ''),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: i == 0 ? FontWeight.w800 : FontWeight.w500,
                          color: i == 0 ? esquema.onSurface : esquema.onSurfaceVariant,
                        ),
                      ),
                      Text('${hoy.add(Duration(days: i)).day}',
                          style: TextStyle(fontSize: 11, color: esquema.onSurfaceVariant)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Barras horizontales con nombre y cantidad (prioridad o locales de los abiertos).
class TarjetaBarras extends StatelessWidget {
  const TarjetaBarras({
    super.key,
    required this.titulo,
    required this.icono,
    required this.datos,
    required this.colorDe,
    this.maximo = 6,
  });

  final String titulo;
  final IconData icono;
  final Map<String, int> datos;
  final Color Function(String) colorDe;

  /// Más filas se suman en «Otros».
  final int maximo;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    var filas = datos.entries.toList();
    if (filas.length > maximo) {
      final resto = filas.skip(maximo - 1).fold<int>(0, (a, e) => a + e.value);
      filas = [...filas.take(maximo - 1), MapEntry('Otros', resto)];
    }
    final mayor = filas.fold<int>(1, (a, e) => e.value > a ? e.value : a);
    return _Tarjeta(
      titulo: titulo,
      icono: icono,
      child: filas.isEmpty
          ? Text('Sin pendientes abiertos.', style: TextStyle(color: esquema.onSurfaceVariant))
          : Column(
              children: [
                for (final (i, e) in filas.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Tooltip(
                      message: '${e.key}: ${e.value}',
                      child: Row(
                        children: [
                          SizedBox(
                            width: 104,
                            child: Text(e.key,
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
                          ),
                          Expanded(
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: e.value / mayor),
                              duration: Duration(milliseconds: 500 + 60 * i),
                              curve: Curves.easeOutCubic,
                              builder: (context, v, _) => Align(
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor: v.clamp(0.02, 1.0),
                                  child: Container(
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: colorDe(e.key),
                                      borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 32,
                            child: Text('${e.value}',
                                textAlign: TextAlign.end,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// Color de prioridad para las barras (gris para «Sin prioridad» o las que no son alta/medio/bajo).
Color colorBarraPrioridad(String p) {
  final c = colorDePrioridad(p);
  return c == Colors.transparent ? const Color(0xFF94A3B8) : c;
}

/// Todas las barras de locales en un solo tono (es una magnitud, no una identidad).
Color colorBarraLocal(String _) => const Color(0xFF0D9488);

/// Separación estándar entre tarjetas de métricas.
const separacionMetricas = SizedBox(height: Medidas.radio + 2);
