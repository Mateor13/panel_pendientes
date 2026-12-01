import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/persona.dart';
import '../state/ajustes_notifier.dart';
import '../state/panel_notifier.dart';
import '../theme/tema.dart';
import '../widgets/pantalla_carga.dart';
import '../widgets/colores.dart';
import '../widgets/comunes.dart';

/// Pantalla de inicio: se elige quién está entrando entre el personal registrado en el panel.
/// No hay contraseña; solo sirve para que los cambios y comentarios queden a nombre de quien los hace.
class InicioPage extends StatefulWidget {
  const InicioPage({super.key});

  @override
  State<InicioPage> createState() => _InicioPageState();
}

class _InicioPageState extends State<InicioPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final panel = context.read<PanelNotifier>();
      if (panel.panel == null && !panel.cargando) panel.cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    final esquema = Theme.of(context).colorScheme;
    final personas = estado.personal.personas;
    final cargado = estado.panel != null;

    final abiertos = <String, int>{
      for (final p in personas)
        p.nombre: estado.panel?.pendientes.where((x) => x.estaAbierta && x.perteneceA(p.nombre)).length ?? 0,
    };

    // Mientras llega la lista de personal, la misma pantalla de carga que al abrir la app.
    if (!cargado && estado.cargando) return const PantallaCarga();

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [const Color(0xFF4F46E5).withAlpha(28), esquema.surface],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  children: [
                    Aparecer(
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          gradient: degradadoMarca,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                                color: const Color(0xFF4F46E5).withAlpha(80),
                                blurRadius: 28,
                                offset: const Offset(0, 12)),
                          ],
                        ),
                        child: const Icon(Icons.task_alt_rounded, color: Colors.white, size: 40),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Aparecer(
                      retraso: 1,
                      child: Text('¿Quién eres?',
                          style: Theme.of(context).textTheme.headlineMedium, textAlign: TextAlign.center),
                    ),
                    const SizedBox(height: 8),
                    Aparecer(
                      retraso: 1,
                      child: Text(
                        'Elige tu nombre para entrar. Tus cambios y comentarios quedarán a tu nombre.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: esquema.onSurfaceVariant),
                      ),
                    ),
                    const SizedBox(height: 28),
                    if (!cargado && estado.cargando)
                      const Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())
                    else if (!cargado)
                      _Error(
                        mensaje: estado.error ?? 'No se pudo cargar el panel.',
                        alReintentar: estado.cargar,
                        alCambiarClave: context.read<AjustesNotifier>().usaIntermediario
                            ? () => context.read<AjustesNotifier>().olvidarClave()
                            : null,
                      )
                    else
                      Wrap(
                        spacing: 14,
                        runSpacing: 14,
                        alignment: WrapAlignment.center,
                        children: [
                          for (var i = 0; i < personas.length; i++)
                            Aparecer(
                              retraso: i + 2,
                              child: _TarjetaPersona(
                                persona: personas[i],
                                abiertos: abiertos[personas[i].nombre] ?? 0,
                                alElegir: () => context.read<AjustesNotifier>().elegir(personas[i]),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TarjetaPersona extends StatefulWidget {
  const _TarjetaPersona({required this.persona, required this.abiertos, required this.alElegir});

  final Persona persona;
  final int abiertos;
  final VoidCallback alElegir;

  @override
  State<_TarjetaPersona> createState() => _TarjetaPersonaState();
}

class _TarjetaPersonaState extends State<_TarjetaPersona> {
  bool _encima = false;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final personal = context.watch<PanelNotifier>().personal;
    final color = colorDeGrupo(widget.persona.nombre, personal);
    return MouseRegion(
      onEnter: (_) => setState(() => _encima = true),
      onExit: (_) => setState(() => _encima = false),
      child: AnimatedScale(
        scale: _encima ? 1.04 : 1,
        duration: Medidas.duracion,
        child: AnimatedContainer(
          duration: Medidas.duracion,
          width: 160,
          decoration: BoxDecoration(
            color: esquema.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _encima ? color : esquema.outlineVariant, width: _encima ? 2 : 1),
            boxShadow: [
              BoxShadow(
                color: (_encima ? color : Colors.black).withAlpha(_encima ? 50 : 12),
                blurRadius: _encima ? 24 : 8,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: widget.alElegir,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
                child: Column(
                  children: [
                    AvatarPersona(nombre: widget.persona.nombre, personal: personal, tamano: 64),
                    const SizedBox(height: 12),
                    Text(widget.persona.nombre,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Pildora(
                      texto: widget.abiertos == 1 ? '1 pendiente' : '${widget.abiertos} pendientes',
                      color: color,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Error extends StatelessWidget {
  const _Error({required this.mensaje, required this.alReintentar, this.alCambiarClave});

  final String mensaje;
  final VoidCallback alReintentar;
  final VoidCallback? alCambiarClave;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Icon(Icons.cloud_off_rounded, size: 36, color: Theme.of(context).colorScheme.error),
              const SizedBox(height: 10),
              Text(mensaje, textAlign: TextAlign.center),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: alReintentar,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reintentar'),
              ),
              if (alCambiarClave != null) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: alCambiarClave,
                  icon: const Icon(Icons.key_rounded),
                  label: const Text('Escribir otra clave de equipo'),
                ),
              ],
            ],
          ),
        ),
      );
}

/// Clave de equipo: se pide una vez por dispositivo cuando la app usa el intermediario de Vercel.
/// No es un login por persona: es la misma clave para todo el equipo.
class ClavePage extends StatefulWidget {
  const ClavePage({super.key});

  @override
  State<ClavePage> createState() => _ClavePageState();
}

class _ClavePageState extends State<ClavePage> {
  final _clave = TextEditingController();
  bool _ver = false;

  @override
  void dispose() {
    _clave.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    final c = _clave.text.trim();
    if (c.isEmpty) return;
    final panel = context.read<PanelNotifier>();
    await context.read<AjustesNotifier>().guardarClave(c);
    // La pantalla siguiente lee el panel; si ya había datos (clave cambiada), se vuelven a pedir.
    if (panel.panel != null) panel.cargar();
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(gradient: degradadoMarca, borderRadius: BorderRadius.circular(22)),
                      child: const Icon(Icons.lock_rounded, color: Colors.white, size: 36),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text('Clave de equipo',
                      textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 8),
                  Text(
                    'Escríbela una sola vez en este dispositivo. Pídesela a quien administra el panel.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: esquema.onSurfaceVariant),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _clave,
                    obscureText: !_ver,
                    autofocus: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.go,
                    onSubmitted: (_) => _entrar(),
                    decoration: InputDecoration(
                      labelText: 'Clave de equipo',
                      prefixIcon: const Icon(Icons.key_rounded),
                      suffixIcon: IconButton(
                        tooltip: _ver ? 'Ocultar' : 'Mostrar',
                        icon: Icon(_ver ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                        onPressed: () => setState(() => _ver = !_ver),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _entrar,
                    icon: const Icon(Icons.login_rounded),
                    label: const Text('Entrar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Se muestra si la app se compiló sin PANEL_URL o PANEL_TOKEN.
class SinConfiguracionPage extends StatelessWidget {
  const SinConfiguracionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    const codigo = TextStyle(fontFamily: 'monospace', fontSize: 13);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.settings_suggest_outlined, size: 40, color: esquema.primary),
                      const SizedBox(height: 12),
                      Text('Falta la configuración', style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 8),
                      Text(
                        'La app se compiló sin la URL y el token del panel. Créalos en el archivo .env '
                        '(puedes copiar .env.example) y vuelve a ejecutar con:',
                        style: TextStyle(color: esquema.onSurfaceVariant),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: esquema.surfaceContainer,
                          borderRadius: BorderRadius.circular(Medidas.radioChico),
                        ),
                        child: const SelectableText(
                          'PANEL_URL=https://script.google.com/macros/s/…/exec\n'
                          'PANEL_TOKEN=…\n\n'
                          'flutter run --dart-define-from-file=.env',
                          style: codigo,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
