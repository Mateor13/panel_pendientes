import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/tema.dart';
import 'comunes.dart';

/// Barrido de brillo sobre los huesos mientras carga. Con las animaciones del sistema apagadas, queda quieto.
class Brillo extends StatefulWidget {
  const Brillo({super.key, required this.child});

  final Widget child;

  @override
  State<Brillo> createState() => _BrilloState();
}

class _BrilloState extends State<Brillo> with SingleTickerProviderStateMixin {
  late final _barrido = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void dispose() {
    _barrido.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _barrido.stop();
      return widget.child;
    }
    if (!_barrido.isAnimating) _barrido.repeat();
    final claro = Theme.of(context).brightness == Brightness.light;
    final luz = claro ? Colors.white.withAlpha(150) : Colors.white.withAlpha(28);
    return AnimatedBuilder(
      animation: _barrido,
      child: widget.child,
      builder: (context, hijo) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (r) {
          final x = -r.width + 3 * r.width * _barrido.value;
          return LinearGradient(
            colors: [Colors.transparent, luz, Colors.transparent],
            stops: const [0.35, 0.5, 0.65],
          ).createShader(Rect.fromLTWH(x - r.width, 0, r.width * 2, r.height));
        },
        child: hijo,
      ),
    );
  }
}

/// Un bloque gris con la forma de lo que va a aparecer (texto, ícono, avatar…).
class Hueso extends StatelessWidget {
  const Hueso({super.key, this.ancho, this.alto = 12, this.radio = 6, this.color});

  final double? ancho;
  final double alto;
  final double radio;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
        width: ancho,
        height: alto,
        decoration: BoxDecoration(
          color: color ?? Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(radio),
        ),
      );
}

/// Aviso que aparece si la carga tarda más de [despues] (Google a veces tarda en despertar el panel).
class AvisoLento extends StatefulWidget {
  const AvisoLento({super.key, this.despues = const Duration(seconds: 8)});

  final Duration despues;

  @override
  State<AvisoLento> createState() => _AvisoLentoState();
}

class _AvisoLentoState extends State<AvisoLento> {
  Timer? _temporizador;
  bool _lento = false;

  @override
  void initState() {
    super.initState();
    _temporizador = Timer(widget.despues, () {
      if (mounted) setState(() => _lento = true);
    });
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      child: !_lento
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: esquema.onSurfaceVariant),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Está tardando más de lo normal. Un momento…',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// La pantalla «Hoy» sin datos: saludo, filtro de personas, cifras y dos listas, con la misma disposición
/// que tendrá al cargar (en escritorio, lo urgente a la izquierda y las métricas a la derecha).
class EsqueletoHoy extends StatelessWidget {
  const EsqueletoHoy({super.key});

  @override
  Widget build(BuildContext context) {
    final amplio = esAmplio(context);
    final secciones = [
      const _SeccionHueso(filas: 3),
      const _SeccionHueso(filas: 2),
    ];
    final contenido = amplio
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: Column(children: secciones)),
              const SizedBox(width: 20),
              const Expanded(flex: 2, child: Column(children: [_TarjetaHueso(alto: 180), _TarjetaHueso(alto: 140)])),
            ],
          )
        : Column(children: secciones);

    return Semantics(
      label: 'Cargando tus pendientes',
      liveRegion: true,
      child: ExcludeSemantics(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(amplio ? 28 : 12, 4, amplio ? 28 : 12, 24),
          children: [
            Centrado(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AvisoLento(),
                  Brillo(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _SaludoHueso(),
                        const SizedBox(height: 14),
                        const Row(
                          children: [
                            Hueso(ancho: 72, alto: 32, radio: 16),
                            SizedBox(width: 8),
                            Hueso(ancho: 84, alto: 32, radio: 16),
                            SizedBox(width: 8),
                            Hueso(ancho: 76, alto: 32, radio: 16),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const _CifrasHueso(),
                        const SizedBox(height: 16),
                        contenido,
                      ],
                    ),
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

/// Tarjeta del saludo: el degradado de la marca apagado, con el texto y el anillo como huesos claros.
class _SaludoHueso extends StatelessWidget {
  const _SaludoHueso();

  @override
  Widget build(BuildContext context) {
    final claro = Colors.white.withAlpha(70);
    return Opacity(
      opacity: 0.55,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), gradient: degradadoMarca),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Hueso(ancho: 210, alto: 22, color: claro),
                  const SizedBox(height: 10),
                  Hueso(ancho: 150, alto: 14, color: claro),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Hueso(ancho: 64, alto: 64, radio: 32, color: claro),
          ],
        ),
      ),
    );
  }
}

/// Las ocho cifras (2 o 4 por fila, como en la página).
class _CifrasHueso extends StatelessWidget {
  const _CifrasHueso();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, caja) {
          final columnas = caja.maxWidth >= 640 ? 4 : 2;
          const hueco = 10.0;
          final ancho = (caja.maxWidth - hueco * (columnas - 1)) / columnas;
          return Wrap(
            spacing: hueco,
            runSpacing: hueco,
            children: [
              for (var i = 0; i < 8; i++)
                SizedBox(
                  width: ancho,
                  child: const Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Hueso(ancho: 32, alto: 32, radio: 10),
                          SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Hueso(ancho: 28, alto: 16),
                                SizedBox(height: 6),
                                Hueso(ancho: 70, alto: 10),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      );
}

/// Una lista («Vencidos», «Para hoy»…): título y unas filas de pendiente.
class _SeccionHueso extends StatelessWidget {
  const _SeccionHueso({required this.filas});

  final int filas;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Hueso(ancho: 20, alto: 20, radio: 6),
                    SizedBox(width: 8),
                    Hueso(ancho: 110, alto: 14),
                  ],
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < filas; i++) _FilaHueso(ancho: i.isEven ? 0.7 : 0.5),
              ],
            ),
          ),
        ),
      );
}

/// Fila de un pendiente: franja de prioridad, título, datos y avatar.
class _FilaHueso extends StatelessWidget {
  const _FilaHueso({required this.ancho});

  final double ancho;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            const Hueso(ancho: 4, alto: 40, radio: 2),
            const SizedBox(width: 12),
            Expanded(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: ancho,
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Hueso(alto: 14),
                    SizedBox(height: 8),
                    Hueso(alto: 10, ancho: 120),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Hueso(ancho: 28, alto: 28, radio: 14),
          ],
        ),
      );
}

class _TarjetaHueso extends StatelessWidget {
  const _TarjetaHueso({required this.alto});

  final double alto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Hueso(ancho: 130, alto: 14),
                const SizedBox(height: 16),
                Hueso(alto: alto - 62, radio: 10),
              ],
            ),
          ),
        ),
      );
}

/// Tarjetas de persona de «¿Quién eres?» mientras llega el personal.
class EsqueletoPersonas extends StatelessWidget {
  const EsqueletoPersonas({super.key, this.cantidad = 2});

  final int cantidad;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Cargando el personal',
        liveRegion: true,
        child: ExcludeSemantics(
          child: Column(
            children: [
              const SizedBox(width: 320, child: AvisoLento()),
              Brillo(
                child: Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  alignment: WrapAlignment.center,
                  children: [
                    for (var i = 0; i < cantidad; i++)
                      Container(
                        width: 160,
                        padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                        ),
                        child: const Column(
                          children: [
                            Hueso(ancho: 64, alto: 64, radio: 32),
                            SizedBox(height: 14),
                            Hueso(ancho: 80, alto: 16),
                            SizedBox(height: 10),
                            Hueso(ancho: 90, alto: 22, radio: 11),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
