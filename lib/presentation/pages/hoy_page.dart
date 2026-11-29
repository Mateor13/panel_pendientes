import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/pendiente.dart';
import '../../domain/usecases/calcular_resumen_hoy.dart';
import '../navegacion.dart';
import '../state/ajustes_notifier.dart';
import '../state/panel_notifier.dart';
import '../theme/tema.dart';
import '../widgets/comunes.dart';
import '../widgets/filtro_persona_chips.dart';
import '../widgets/metricas_hoy.dart';
import '../widgets/pendiente_tile.dart';

/// Lo urgente del día, la semana en cifras y la carga de cada persona.
class HoyPage extends StatelessWidget {
  const HoyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    final r = estado.resumenHoy;
    final amplio = esAmplio(context);
    final esquema = Theme.of(context).colorScheme;

    final secciones = <Widget>[
      _Seccion(titulo: 'Vencidos', icono: Icons.warning_amber_rounded, lista: r.vencidos, color: esquema.error),
      _Seccion(titulo: 'Para hoy', icono: Icons.today_rounded, lista: r.paraHoy, color: esquema.primary),
      _Seccion(
        titulo: 'Listos para retomar',
        icono: Icons.play_circle_outline_rounded,
        lista: r.paraRetomar,
        color: const Color(0xFF16A34A),
      ),
      _Seccion(
        titulo: 'Prioridad alta sin fecha',
        icono: Icons.priority_high_rounded,
        lista: r.altaSinFecha,
        color: const Color(0xFFEA580C),
      ),
      _Seccion(
        titulo: 'Sin movimiento hace ${Pendiente.diasParaEstancada}+ días',
        icono: Icons.hourglass_bottom_rounded,
        lista: r.estancados,
        color: const Color(0xFFD97706),
      ),
      if (r.sinUrgencias)
        const Card(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Vacio(
              icono: Icons.celebration_rounded,
              titulo: 'Nada urgente por ahora',
              detalle: 'Todo está al día. Buen momento para adelantar lo que viene.',
            ),
          ),
        ),
    ];

    final m = estado.metricas;
    final cifras = MosaicoCifras(m: m, completadosSemana: r.completadosSemana);
    final graficos = <Widget>[
      TarjetaEstados(m: m),
      separacionMetricas,
      TarjetaSemana(m: m),
      separacionMetricas,
      _Carga(r: r),
      separacionMetricas,
      TarjetaBarras(
        titulo: 'Abiertos por prioridad',
        icono: Icons.flag_outlined,
        datos: m.porPrioridad,
        colorDe: colorBarraPrioridad,
      ),
      separacionMetricas,
      TarjetaBarras(
        titulo: 'Abiertos por local',
        icono: Icons.place_outlined,
        datos: m.porLocal,
        colorDe: colorBarraLocal,
      ),
    ];

    // Escritorio: urgente a la izquierda y métricas a la derecha.
    // Teléfono: cifras, luego lo urgente y al final los gráficos.
    final contenido = amplio
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Aparecer(child: cifras),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: Column(children: _espaciar(secciones))),
                  const SizedBox(width: 20),
                  Expanded(flex: 2, child: Column(children: graficos)),
                ],
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              cifras,
              const SizedBox(height: 16),
              ..._espaciar(secciones),
              const SizedBox(height: 4),
              ...graficos
            ],
          );

    return ListView(
      padding: EdgeInsets.fromLTRB(amplio ? 28 : 12, 4, amplio ? 28 : 12, 96),
      children: [
        Centrado(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Aparecer(child: _Saludo(r: r)),
              const SizedBox(height: 14),
              const SingleChildScrollView(scrollDirection: Axis.horizontal, child: FiltroPersonaChips()),
              const SizedBox(height: 14),
              contenido,
            ],
          ),
        ),
      ],
    );
  }

  static List<Widget> _espaciar(List<Widget> hijos) => [
        for (var i = 0; i < hijos.length; i++) Aparecer(retraso: i, child: hijos[i]),
      ];
}

/// Tarjeta de bienvenida con degradado: saludo y lo más importante en una frase.
class _Saludo extends StatelessWidget {
  const _Saludo({required this.r});

  final ResumenHoy r;

  @override
  Widget build(BuildContext context) {
    final yo = context.watch<AjustesNotifier>().yo?.nombre;
    final h = DateTime.now().hour;
    final saludo = h < 12 ? 'Buenos días' : (h < 19 ? 'Buenas tardes' : 'Buenas noches');
    final frase = r.sinUrgencias
        ? 'No hay nada urgente. ¡Vas al día!'
        : [
            if (r.vencidos.isNotEmpty) '${r.vencidos.length} vencido${r.vencidos.length == 1 ? '' : 's'}',
            if (r.paraHoy.isNotEmpty) '${r.paraHoy.length} para hoy',
            if (r.paraRetomar.isNotEmpty) '${r.paraRetomar.length} para retomar',
          ].join(' · ');
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: degradadoMarca,
        boxShadow: [
          BoxShadow(color: const Color(0xFF4F46E5).withAlpha(70), blurRadius: 24, offset: const Offset(0, 10))
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  yo == null ? '$saludo 👋' : '$saludo, $yo 👋',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  frase.isEmpty ? 'Revisa lo pendiente de la semana.' : frase,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white.withAlpha(225)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _Anillo(abiertos: r.abiertos, completados: r.completadosSemana),
        ],
      ),
    );
  }
}

/// Anillo de progreso: completados de la semana frente a lo que sigue abierto.
class _Anillo extends StatelessWidget {
  const _Anillo({required this.abiertos, required this.completados});

  final int abiertos;
  final int completados;

  @override
  Widget build(BuildContext context) {
    final total = abiertos + completados;
    final avance = total == 0 ? 0.0 : completados / total;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: avance),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => SizedBox(
        width: 64,
        height: 64,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: v,
              strokeWidth: 6,
              strokeCap: StrokeCap.round,
              color: Colors.white,
              backgroundColor: Colors.white.withAlpha(60),
            ),
            Center(
              child: Text(
                '${(v * 100).round()}%',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion({required this.titulo, required this.icono, required this.lista, required this.color});

  final String titulo;
  final IconData icono;
  final List<Pendiente> lista;
  final Color color;

  static const _maximo = 8;

  @override
  Widget build(BuildContext context) {
    if (lista.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [color.withAlpha(34), color.withAlpha(0)]),
              ),
              child: TituloSeccion(titulo, color: color, cantidad: lista.length, icono: icono),
            ),
            const SizedBox(height: 4),
            for (final p in lista.take(_maximo))
              PendienteTile(pendiente: p, onTap: () => abrirDetalle(context, p.tarea)),
            if (lista.length > _maximo)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Text('… y ${lista.length - _maximo} más',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _Carga extends StatelessWidget {
  const _Carga({required this.r});

  final ResumenHoy r;

  @override
  Widget build(BuildContext context) {
    final personal = context.watch<PanelNotifier>().personal;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TituloSeccion('Carga por persona', icono: Icons.groups_2_outlined),
            const SizedBox(height: 14),
            for (final e in r.cargaPorPersona.entries) ...[
              _FilaCarga(
                  nombre: e.key,
                  abiertos: e.value,
                  avatar: AvatarPersona(nombre: e.key, personal: personal, tamano: 30)),
              const SizedBox(height: 12),
            ],
            Text(
              'Verde hasta 5 abiertos, ámbar hasta 10, rojo más de 10.',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilaCarga extends StatelessWidget {
  const _FilaCarga({required this.nombre, required this.abiertos, required this.avatar});

  final String nombre;
  final int abiertos;
  final Widget avatar;

  @override
  Widget build(BuildContext context) {
    final color = switch (nivelDeCarga(abiertos)) {
      NivelCarga.ligera => const Color(0xFF16A34A),
      NivelCarga.media => const Color(0xFFD97706),
      NivelCarga.alta => const Color(0xFFDC2626),
    };
    return Row(
      children: [
        avatar,
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(nombre, style: const TextStyle(fontWeight: FontWeight.w600))),
                  Text('$abiertos abiertos', style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 6),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: (abiertos / 12).clamp(0.03, 1.0)),
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => LinearProgressIndicator(
                  value: v,
                  color: color,
                  backgroundColor: color.withAlpha(36),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
