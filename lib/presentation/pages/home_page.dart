import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/accion_externa.dart';
import '../../domain/entities/nuevo_pendiente.dart';
import '../navegacion.dart';
import '../state/acciones_externas_notifier.dart';
import '../state/ajustes_notifier.dart';
import '../state/panel_notifier.dart';
import '../state/recordatorios_notifier.dart';
import '../theme/tema.dart';
import '../widgets/aviso_actualizacion.dart';
import '../widgets/comunes.dart';
import '../widgets/esqueleto.dart';
import '../widgets/hoja_voz.dart';
import 'ajustes_page.dart';
import 'calendario_page.dart';
import 'hoy_page.dart';
import 'lista_page.dart';
import 'tablero_page.dart';

class _Seccion {
  const _Seccion(this.titulo, this.icono, this.iconoElegido, this.pagina);

  final String titulo;
  final IconData icono;
  final IconData iconoElegido;
  final Widget pagina;
}

/// El orden coincide con [Seccion] (los enlaces abren una sección por su índice).
const _secciones = <_Seccion>[
  _Seccion('Hoy', Icons.wb_sunny_outlined, Icons.wb_sunny_rounded, HoyPage()),
  _Seccion('Calendario', Icons.calendar_month_outlined, Icons.calendar_month_rounded, CalendarioPage()),
  _Seccion('Lista', Icons.table_rows_outlined, Icons.table_rows_rounded, ListaPage()),
  _Seccion('Tablero', Icons.view_kanban_outlined, Icons.view_kanban_rounded, TableroPage()),
];

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _indice = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final estado = context.read<PanelNotifier>();
      estado.cargarPreferencias();
      // Si se viene de la pantalla de inicio, el panel ya está cargado.
      if (estado.panel == null) estado.cargar();
    });
  }

  /// Atiende lo que pidió el Asistente, un atajo o un enlace, cuando el panel ya cargó.
  void _atenderExterna(AccionExterna accion) {
    context.read<AccionesExternasNotifier>().consumir();
    switch (accion) {
      case AbrirSeccion(:final seccion):
        setState(() => _indice = seccion.index);
      case NuevoPorEnlace(:final tarea, :final fecha):
        final yo = context.read<AjustesNotifier>().yo ?? context.read<PanelNotifier>().personal.personas.first;
        abrirFormulario(
          context,
          fecha: fecha,
          inicial: NuevoPendiente(tarea: tarea, estado: '', prioridad: '', responsables: [yo]),
        );
    }
  }

  void _abrirAjustes() => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AjustesPage()));

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    final externa = context.watch<AccionesExternasNotifier>().pendiente;
    if (externa != null && estado.panel != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Pudo atenderse en un cuadro anterior: se vuelve a leer para no abrir dos veces lo mismo.
        final accion = context.read<AccionesExternasNotifier>().pendiente;
        if (mounted && accion != null) _atenderExterna(accion);
      });
    }
    // Si a quien eligió entrar lo quitaron del personal, vuelve a la pantalla de inicio.
    final yo = context.watch<AjustesNotifier>().yo;
    if (estado.panel != null && yo != null && !estado.personal.personas.contains(yo)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<AjustesNotifier>().cambiarPersona();
      });
    }
    // Los recordatorios del teléfono siguen a los pendientes de quien usa la app.
    final pendientes = estado.panel?.pendientes;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<RecordatoriosNotifier>().sincronizar(pendientes, yo?.nombre);
    });
    // Primera carga (aún no hay nada que mostrar): la página con su forma, sin datos.
    final primeraCarga = estado.panel == null && estado.cargando;
    final amplio = esAmplio(context);
    final seccion = _secciones[_indice];

    final cuerpo = Column(
      children: [
        _Encabezado(
          titulo: seccion.titulo,
          icono: seccion.iconoElegido,
          amplio: amplio,
          acciones: _Acciones(alAjustes: _abrirAjustes, enColumna: false),
        ),
        AnimatedSize(
          duration: Medidas.duracion,
          child: Column(
            children: [
              if (estado.cargando && !primeraCarga) const LinearProgressIndicator(minHeight: 2),
              const AvisoActualizacion(),
              if (estado.mostrandoCopia)
                const _Aviso(
                  icono: Icons.cloud_off_rounded,
                  texto: 'Sin conexión: se muestra la última copia guardada. Los cambios necesitan conexión.',
                ),
              if (estado.error != null)
                _Aviso(
                  icono: Icons.error_outline_rounded,
                  texto: estado.error!,
                  error: true,
                  alCerrar: estado.limpiarError,
                ),
            ],
          ),
        ),
        Expanded(
          child: primeraCarga
              ? const EsqueletoHoy()
              : estado.panel == null
              ? Vacio(
                  icono: Icons.cloud_sync_outlined,
                  titulo: 'Sin datos todavía',
                  detalle: 'Revisa la conexión en Ajustes y vuelve a intentar.',
                  accion: FilledButton.icon(
                    onPressed: estado.cargar,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Actualizar'),
                  ),
                )
              : AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (hijo, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(scale: Tween(begin: 0.985, end: 1.0).animate(anim), child: hijo),
                  ),
                  child: KeyedSubtree(key: ValueKey(_indice), child: seccion.pagina),
                ),
        ),
      ],
    );

    if (amplio) {
      return Scaffold(
        body: Row(
          children: [
            _MenuLateral(
              indice: _indice,
              alElegir: (i) => setState(() => _indice = i),
              alNuevo: estado.panel == null ? null : () => abrirFormulario(context),
              alAjustes: _abrirAjustes,
            ),
            const VerticalDivider(width: 1),
            Expanded(child: SafeArea(child: cuerpo)),
          ],
        ),
      );
    }

    return Scaffold(
      body: SafeArea(bottom: false, child: cuerpo),
      floatingActionButton: estado.panel == null
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FloatingActionButton.small(
                  heroTag: 'voz',
                  tooltip: 'Agendar por voz',
                  backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                  foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer,
                  onPressed: () => agendarPorVoz(context),
                  child: const Icon(Icons.mic_rounded),
                ),
                const SizedBox(height: 12),
                FloatingActionButton.extended(
                  heroTag: 'nuevo',
                  onPressed: () => abrirFormulario(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Nuevo'),
                ),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: (i) => setState(() => _indice = i),
        destinations: [
          for (final s in _secciones)
            NavigationDestination(icon: Icon(s.icono), selectedIcon: Icon(s.iconoElegido), label: s.titulo),
        ],
      ),
    );
  }
}

/// Barra superior de cada sección: título grande y la fecha de hoy.
class _Encabezado extends StatelessWidget {
  const _Encabezado({required this.titulo, required this.icono, required this.amplio, required this.acciones});

  final String titulo;
  final IconData icono;
  final bool amplio;
  final Widget acciones;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final hoy = DateFormat("EEEE d 'de' MMMM", 'es_ES').format(DateTime.now());
    return Padding(
      padding: EdgeInsets.fromLTRB(amplio ? 28 : 16, amplio ? 20 : 10, amplio ? 20 : 8, 8),
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: Medidas.duracion,
            transitionBuilder: (h, a) => ScaleTransition(scale: a, child: h),
            child: Container(
              key: ValueKey(icono),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: degradadoMarca,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icono, color: Colors.white, size: 20),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: Theme.of(context).textTheme.headlineSmall),
                Text(
                  hoy[0].toUpperCase() + hoy.substring(1),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (!amplio) acciones else const _Acciones(alAjustes: null, enColumna: false, soloVista: true),
        ],
      ),
    );
  }
}

class _Acciones extends StatelessWidget {
  const _Acciones({required this.alAjustes, required this.enColumna, this.soloVista = false});

  final VoidCallback? alAjustes;
  final bool enColumna;

  /// En escritorio los ajustes están en el menú lateral: aquí solo quedan compacto y actualizar.
  final bool soloVista;

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    final botones = [
      IconButton(
        icon: Icon(estado.compacto ? Icons.unfold_more_rounded : Icons.unfold_less_rounded),
        tooltip: estado.compacto ? 'Vista cómoda' : 'Vista compacta',
        onPressed: estado.alternarCompacto,
      ),
      IconButton(
        icon: const Icon(Icons.refresh_rounded),
        tooltip: 'Actualizar',
        onPressed: estado.cargando ? null : estado.cargar,
      ),
      if (!soloVista && alAjustes != null)
        IconButton(icon: const Icon(Icons.settings_outlined), tooltip: 'Ajustes', onPressed: alAjustes),
    ];
    return enColumna ? Column(children: botones) : Row(mainAxisSize: MainAxisSize.min, children: botones);
  }
}

/// Menú lateral de escritorio, al estilo de la barra de Notion.
class _MenuLateral extends StatelessWidget {
  const _MenuLateral({required this.indice, required this.alElegir, required this.alNuevo, required this.alAjustes});

  final int indice;
  final ValueChanged<int> alElegir;
  final VoidCallback? alNuevo;
  final VoidCallback alAjustes;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final yo = context.watch<AjustesNotifier>().yo?.nombre ?? '';
    final personal = context.watch<PanelNotifier>().personal;
    return Container(
      width: 240,
      color: esquema.surfaceContainerLow,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        gradient: degradadoMarca,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.task_alt_rounded, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Text('Pendientes',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: alNuevo,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Nuevo'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Agendar por voz',
                    style: IconButton.styleFrom(minimumSize: const Size(46, 46)),
                    onPressed: alNuevo == null ? null : () => agendarPorVoz(context),
                    icon: const Icon(Icons.mic_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < _secciones.length; i++)
                _ItemMenu(
                  icono: i == indice ? _secciones[i].iconoElegido : _secciones[i].icono,
                  texto: _secciones[i].titulo,
                  elegido: i == indice,
                  alTocar: () => alElegir(i),
                ),
              const Spacer(),
              const Divider(),
              const SizedBox(height: 8),
              _ItemMenu(icono: Icons.settings_outlined, texto: 'Ajustes', elegido: false, alTocar: alAjustes),
              if (yo.isNotEmpty)
                Tooltip(
                  message: 'Cambiar de persona',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => context.read<AjustesNotifier>().cambiarPersona(),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                      child: Row(
                        children: [
                          AvatarPersona(nombre: yo, personal: personal, tamano: 28),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(yo, style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text('Cambiar de persona',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: esquema.onSurfaceVariant)),
                              ],
                            ),
                          ),
                          Icon(Icons.swap_horiz_rounded, size: 18, color: esquema.onSurfaceVariant),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemMenu extends StatelessWidget {
  const _ItemMenu({required this.icono, required this.texto, required this.elegido, required this.alTocar});

  final IconData icono;
  final String texto;
  final bool elegido;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: elegido ? esquema.primaryContainer.withAlpha(170) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: alTocar,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                Icon(icono, size: 20, color: elegido ? esquema.primary : esquema.onSurfaceVariant),
                const SizedBox(width: 12),
                Text(
                  texto,
                  style: TextStyle(
                    fontWeight: elegido ? FontWeight.w700 : FontWeight.w500,
                    color: elegido ? esquema.onSurface : esquema.onSurfaceVariant,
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

class _Aviso extends StatelessWidget {
  const _Aviso({required this.icono, required this.texto, this.error = false, this.alCerrar});

  final IconData icono;
  final String texto;
  final bool error;
  final VoidCallback? alCerrar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final fondo = error ? esquema.errorContainer : esquema.tertiaryContainer;
    final frente = error ? esquema.onErrorContainer : esquema.onTertiaryContainer;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(Medidas.radio)),
      child: Row(
        children: [
          Icon(icono, color: frente, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(texto, style: TextStyle(color: frente))),
          if (alCerrar != null)
            IconButton(
                icon: Icon(Icons.close_rounded, color: frente, size: 18), onPressed: alCerrar, tooltip: 'Cerrar'),
        ],
      ),
    );
  }
}
