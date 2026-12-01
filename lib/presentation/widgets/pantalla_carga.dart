import 'dart:async';

import 'package:flutter/material.dart';

/// Pantalla de carga mientras se baja el panel por primera vez: el logo, un texto y una barra de progreso.
/// Si tarda más de [aviso], dice que está tardando (Google a veces tarda en despertar el panel).
class PantallaCarga extends StatefulWidget {
  const PantallaCarga({super.key, this.texto = 'Cargando tus pendientes…', this.aviso = const Duration(seconds: 8)});

  final String texto;
  final Duration aviso;

  @override
  State<PantallaCarga> createState() => _PantallaCargaState();
}

class _PantallaCargaState extends State<PantallaCarga> with SingleTickerProviderStateMixin {
  late final _latido = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat(reverse: true);
  Timer? _temporizador;
  bool _lento = false;

  @override
  void initState() {
    super.initState();
    _temporizador = Timer(widget.aviso, () {
      if (mounted) setState(() => _lento = true);
    });
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    _latido.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final textos = Theme.of(context).textTheme;
    final sinAnimaciones = MediaQuery.disableAnimationsOf(context);
    final logo = Container(
      width: 112,
      height: 112,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(28), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset('assets/logo_app.png', fit: BoxFit.cover, semanticLabel: 'Pendientes'),
    );
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (sinAnimaciones)
                  logo
                else
                  ScaleTransition(
                    scale: Tween(begin: 0.96, end: 1.04)
                        .animate(CurvedAnimation(parent: _latido, curve: Curves.easeInOut)),
                    child: logo,
                  ),
                const SizedBox(height: 28),
                Text('Pendientes', style: textos.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(widget.texto, style: textos.bodyMedium?.copyWith(color: esquema.onSurfaceVariant)),
                const SizedBox(height: 22),
                SizedBox(
                  width: 180,
                  child: LinearProgressIndicator(minHeight: 4, borderRadius: BorderRadius.circular(4)),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  child: _lento
                      ? Padding(
                          padding: const EdgeInsets.only(top: 18),
                          child: Text(
                            'Está tardando más de lo normal. Un momento…',
                            textAlign: TextAlign.center,
                            style: textos.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
                          ),
                        )
                      : const SizedBox(width: 180),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
