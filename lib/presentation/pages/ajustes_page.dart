import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/entities/actualizacion.dart';
import '../../domain/entities/persona.dart';
import '../state/actualizacion_notifier.dart';
import '../state/ajustes_notifier.dart';
import '../state/panel_notifier.dart';
import '../theme/tema.dart';
import '../widgets/comunes.dart';
import '../widgets/editor_avisos.dart';
import '../widgets/editor_opciones.dart';
import '../widgets/editor_recordatorios.dart';

/// Ajustes: quién está usando la app, el personal, las opciones de los pendientes y el resumen semanal.
/// La URL y el token no se escriben aquí: vienen del archivo .env al compilar.
class AjustesPage extends StatefulWidget {
  const AjustesPage({super.key});

  @override
  State<AjustesPage> createState() => _AjustesPageState();
}

class _AjustesPageState extends State<AjustesPage> {
  final _nombreNuevo = TextEditingController();
  final _correoNuevo = TextEditingController();
  String _mensajePersonal = '';
  Persona? _porQuitar;

  @override
  void dispose() {
    _nombreNuevo.dispose();
    _correoNuevo.dispose();
    super.dispose();
  }

  Future<void> _cambiarPersona() async {
    final ajustes = context.read<AjustesNotifier>();
    // Se cierra Ajustes y la app vuelve sola a la pantalla de inicio.
    Navigator.of(context).popUntil((r) => r.isFirst);
    await ajustes.cambiarPersona();
  }

  Future<void> _agregarPersona() async {
    final panel = context.read<PanelNotifier>();
    setState(() => _mensajePersonal = 'Agregando…');
    final error = await panel.agregarPersona(_nombreNuevo.text, _correoNuevo.text);
    if (!mounted) return;
    setState(() {
      _mensajePersonal = error ?? 'Listo: ya aparece en el calendario.';
      if (error == null) {
        _nombreNuevo.clear();
        _correoNuevo.clear();
      }
    });
  }

  Future<void> _quitarPersona(Persona p) async {
    if (_porQuitar != p) {
      setState(() => _porQuitar = p); // primer toque: pide confirmar
      return;
    }
    final panel = context.read<PanelNotifier>();
    final error = await panel.quitarPersona(p);
    if (!mounted) return;
    setState(() {
      _porQuitar = null;
      _mensajePersonal = error ?? 'Se quitó a ${p.nombre}. Sus pendientes no cambian.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final personal = context.watch<PanelNotifier>().personal;
    final personas = personal.personas;
    final ajustes = context.watch<AjustesNotifier>();
    final yo = ajustes.yo;
    final esquema = Theme.of(context).colorScheme;

    final sesion = _Tarjeta(
      icono: Icons.badge_outlined,
      titulo: 'Estás usando la app como',
      subtitulo: 'Tus cambios y comentarios quedan a tu nombre.',
      children: [
        Row(
          children: [
            if (yo != null) AvatarPersona(nombre: yo.nombre, personal: personal, tamano: 44),
            const SizedBox(width: 14),
            Expanded(
              child: Text(yo?.nombre ?? '—', style: Theme.of(context).textTheme.titleLarge),
            ),
            OutlinedButton.icon(
              onPressed: _cambiarPersona,
              icon: const Icon(Icons.swap_horiz_rounded),
              label: const Text('Cambiar'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration:
              BoxDecoration(color: esquema.surfaceContainer, borderRadius: BorderRadius.circular(Medidas.radio)),
          child: Row(
            children: [
              Icon(Icons.lock_outline_rounded, size: 18, color: esquema.onSurfaceVariant),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  ajustes.usaIntermediario
                      ? 'Conexión a través del servidor seguro (${ajustes.servidor}). '
                          'El token del panel no está en este dispositivo.'
                      : (ajustes.servidor.isEmpty
                          ? 'Conexión configurada en el archivo .env'
                          : 'Conectado a ${ajustes.servidor} (configurado en el archivo .env)'),
                  style: TextStyle(color: esquema.onSurfaceVariant, fontSize: 13),
                ),
              ),
              if (ajustes.usaIntermediario)
                TextButton(
                  onPressed: () {
                    Navigator.of(context).popUntil((r) => r.isFirst);
                    ajustes.olvidarClave();
                  },
                  child: const Text('Cambiar clave'),
                ),
            ],
          ),
        ),
      ],
    );

    final equipo = _Tarjeta(
      icono: Icons.groups_2_outlined,
      titulo: 'Personal',
      subtitulo: 'Cada persona tiene su color en el calendario y sus pendientes son los que tiene como responsable.',
      children: [
        for (final p in personas)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: AvatarPersona(nombre: p.nombre, personal: personal, tamano: 34),
            title: Text(p.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(p == yo ? 'Tú' : (p.esBase ? 'Fijo' : '')),
            trailing: p.esBase || p == yo
                ? null
                : AnimatedSwitcher(
                    duration: Medidas.duracion,
                    child: _porQuitar == p
                        ? FilledButton.tonal(
                            key: const ValueKey('seguro'),
                            style: FilledButton.styleFrom(
                              backgroundColor: esquema.errorContainer,
                              foregroundColor: esquema.onErrorContainer,
                              minimumSize: const Size(0, 36),
                            ),
                            onPressed: () => _quitarPersona(p),
                            child: const Text('¿Seguro?'),
                          )
                        : TextButton(
                            key: const ValueKey('quitar'),
                            onPressed: () => _quitarPersona(p),
                            child: const Text('Quitar'),
                          ),
                  ),
          ),
        const Divider(height: 24),
        TextField(
          controller: _nombreNuevo,
          maxLength: 20,
          decoration: const InputDecoration(
            labelText: 'Nombre de la persona nueva',
            prefixIcon: Icon(Icons.person_add_alt_1_outlined),
            counterText: '',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _correoNuevo,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Correo para sus avisos (opcional)',
            prefixIcon: Icon(Icons.alternate_email_rounded),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _agregarPersona,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Agregar persona'),
        ),
        AnimatedSize(
          duration: Medidas.duracion,
          child: _mensajePersonal.isEmpty
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_mensajePersonal, style: TextStyle(color: esquema.onSurfaceVariant)),
                ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Centrado(
              ancho: 640,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Aparecer(child: sesion),
                  const SizedBox(height: 16),
                  Aparecer(retraso: 1, child: equipo),
                  const SizedBox(height: 16),
                  const Aparecer(
                    retraso: 2,
                    child: _Tarjeta(
                      icono: Icons.tune_rounded,
                      titulo: 'Opciones de los pendientes',
                      subtitulo: 'Estados, prioridades y locales que se pueden elegir en todo el equipo.',
                      children: [EditorOpciones()],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Aparecer(
                    retraso: 3,
                    child: _Tarjeta(
                      icono: Icons.mark_email_unread_outlined,
                      titulo: 'Resumen semanal por correo',
                      subtitulo: 'Un correo el día que elijas con lo completado, lo atrasado y lo que viene.',
                      children: [EditorAvisos()],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Aparecer(
                    retraso: 4,
                    child: _Tarjeta(
                      icono: Icons.notifications_active_outlined,
                      titulo: 'Recordatorios',
                      subtitulo: 'Una notificación en este teléfono antes de cada pendiente tuyo con fecha.',
                      children: [EditorRecordatorios()],
                    ),
                  ),
                  if (kIsWeb) ...[
                    const SizedBox(height: 16),
                    const Aparecer(
                      retraso: 4,
                      child: _Tarjeta(
                        icono: Icons.android_rounded,
                        titulo: 'App para Android',
                        subtitulo: 'Instálala en el teléfono: se actualiza sola cuando sale una versión nueva.',
                        children: [_DescargaApk()],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  const _Version(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.icono, required this.titulo, required this.subtitulo, required this.children});

  final IconData icono;
  final String titulo;
  final String subtitulo;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: esquema.primaryContainer, borderRadius: BorderRadius.circular(10)),
                  child: Icon(icono, color: esquema.primary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo, style: Theme.of(context).textTheme.titleMedium),
                      Text(subtitulo,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: esquema.onSurfaceVariant)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Versión instalada y botón para buscar una nueva (solo en la APK).
class _Version extends StatefulWidget {
  const _Version();

  @override
  State<_Version> createState() => _VersionState();
}

class _VersionState extends State<_Version> {
  String _mensaje = '';

  Future<void> _buscar() async {
    final a = context.read<ActualizacionNotifier>();
    setState(() => _mensaje = 'Buscando…');
    final m = await a.buscarAhora();
    if (mounted) setState(() => _mensaje = m);
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<ActualizacionNotifier>();
    final version = a.versionInstalada;
    if (version == null && !a.puedeActualizarse) return const SizedBox.shrink();
    final esquema = Theme.of(context).colorScheme;
    return Column(
      children: [
        Text('Pendientes ${version ?? ''}'.trim(), style: TextStyle(color: esquema.onSurfaceVariant)),
        if (a.puedeActualizarse)
          TextButton.icon(
            onPressed: a.buscando ? null : _buscar,
            icon: const Icon(Icons.system_update_rounded, size: 18),
            label: const Text('Buscar actualizaciones'),
          ),
        if (_mensaje.isNotEmpty)
          Text(_mensaje,
              textAlign: TextAlign.center, style: TextStyle(color: esquema.onSurfaceVariant, fontSize: 12.5)),
      ],
    );
  }
}

/// Botón para descargar la última APK publicada (solo en la web).
class _DescargaApk extends StatefulWidget {
  const _DescargaApk();

  @override
  State<_DescargaApk> createState() => _DescargaApkState();
}

class _DescargaApkState extends State<_DescargaApk> {
  late final Future<ApkPublicada?> _apk = context.read<ActualizacionNotifier>().apkPublicada();

  Future<void> _descargar(Actualizacion apk) async {
    final url = context.read<ActualizacionNotifier>().direccionDe(apk.archivo);
    if (url != null) await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final nota = TextStyle(color: esquema.onSurfaceVariant, fontSize: 12.5);
    return FutureBuilder<ApkPublicada?>(
      future: _apk,
      builder: (context, s) {
        if (s.connectionState != ConnectionState.done) return const LinearProgressIndicator();
        final apk = s.data;
        final principal = apk?.principal;
        if (s.hasError || apk == null || principal == null) {
          return Text('No hay una versión para descargar en este momento.', style: nota);
        }
        final antigua = apk.antigua;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: () => _descargar(principal),
              icon: const Icon(Icons.download_rounded),
              label: Text('Descargar la APK (${[
                apk.version,
                principal.tamanoLegible
              ].where((x) => x.isNotEmpty).join(' · ')})'),
            ),
            if (antigua != null && antigua != principal)
              TextButton(
                onPressed: () => _descargar(antigua),
                child: const Text('¿Teléfono antiguo de 32 bits? Descarga esta otra'),
              ),
            const SizedBox(height: 8),
            Text(
              'Ábrela desde el teléfono. Android pedirá permitir instalar apps de este navegador una vez. '
              'Si ya la tienes, se instala encima sin perder nada.',
              style: nota,
            ),
          ],
        );
      },
    );
  }
}
