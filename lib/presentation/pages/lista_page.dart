import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/pendiente.dart';
import '../../domain/usecases/agrupar_pendientes.dart';
import '../navegacion.dart';
import '../state/panel_notifier.dart';
import '../theme/tema.dart';
import '../widgets/barra_filtros.dart';
import '../widgets/colores.dart';
import '../widgets/comunes.dart';
import '../widgets/hoja_lote.dart';
import '../widgets/pendiente_tile.dart';

/// Todos los pendientes, como una base de datos de Notion: en pantallas anchas es una tabla con columnas;
/// en el teléfono, tarjetas. Usa los mismos filtros que la agenda; se puede agrupar y seleccionar varios.
class ListaPage extends StatefulWidget {
  const ListaPage({super.key});

  @override
  State<ListaPage> createState() => _ListaPageState();
}

class _ListaPageState extends State<ListaPage> {
  final Set<String> _plegados = {};

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    final ahora = DateTime.now();
    final lista = estado.filtrados()..sort(_porFecha);
    final grupos = agruparPendientes(
      lista,
      estado.agruparPor,
      ahora,
      estados: estado.panel?.configuracion.opciones.estados ?? const [],
      personal: estado.personal,
    );
    final seleccionando = estado.seleccion.isNotEmpty;
    final amplio = esAmplio(context);
    final tabla = _usaTabla(context);
    final margen = amplio ? 28.0 : 12.0;

    final filas = <Widget>[];
    for (final g in grupos.entries) {
      final plegado = _plegados.contains(g.key);
      if (g.key.isNotEmpty) {
        filas.add(_CabeceraGrupo(
          nombre: g.key,
          modo: estado.agruparPor,
          cantidad: g.value.length,
          plegado: plegado,
          alTocar: () => setState(() => plegado ? _plegados.remove(g.key) : _plegados.add(g.key)),
        ));
      }
      if (!plegado) {
        for (var i = 0; i < g.value.length; i++) {
          final p = g.value[i];
          filas.add(Aparecer(
            key: ValueKey('${g.key}/${p.tarea}'),
            retraso: i,
            child: tabla ? _FilaTabla(pendiente: p, alTocar: () => _tocar(p)) : _fila(context, estado, p),
          ));
        }
      }
    }

    return Column(
      children: [
        const BarraFiltros(),
        Padding(
          padding: EdgeInsets.fromLTRB(margen, 0, margen, 6),
          child: AnimatedSwitcher(
            duration: Medidas.duracion,
            child: seleccionando
                ? Row(
                    key: const ValueKey('sel'),
                    children: [
                      IconButton(
                        tooltip: 'Cancelar selección',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: estado.limpiarSeleccion,
                      ),
                      Text('${estado.seleccion.length} seleccionados',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      TextButton(
                          onPressed: () => estado.seleccionarTodos(lista), child: const Text('Seleccionar todos')),
                      const Spacer(),
                    ],
                  )
                : Row(
                    key: const ValueKey('normal'),
                    children: [
                      _MenuAgrupar(actual: estado.agruparPor),
                      const Spacer(),
                      Text(
                        '${lista.length} ${lista.length == 1 ? 'pendiente' : 'pendientes'}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                      if (amplio) ...[
                        const SizedBox(width: 12),
                        Tooltip(
                          message: 'Mantén pulsada una fila para seleccionar varias',
                          child:
                              Icon(Icons.info_outline_rounded, size: 16, color: Theme.of(context).colorScheme.outline),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
        Expanded(
          child: lista.isEmpty
              ? Vacio(
                  icono: Icons.search_off_rounded,
                  titulo: 'Sin resultados',
                  detalle: 'Prueba con otros filtros o crea un pendiente nuevo.',
                  accion: estado.criterios.activo
                      ? OutlinedButton.icon(
                          onPressed: estado.limpiarCriterios,
                          icon: const Icon(Icons.filter_alt_off_outlined),
                          label: const Text('Quitar filtros'),
                        )
                      : null,
                )
              : tabla
                  ? Padding(
                      padding: EdgeInsets.fromLTRB(margen, 0, margen, 0),
                      child: Card(
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            const _EncabezadoTabla(),
                            const Divider(),
                            Expanded(
                              child: ListView(padding: const EdgeInsets.only(bottom: 24), children: filas),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView(padding: const EdgeInsets.only(bottom: 96), children: filas),
        ),
        AnimatedSize(
          duration: Medidas.duracion,
          child: seleccionando
              ? SafeArea(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(margen, 8, margen, 8),
                    child: FilledButton.icon(
                      icon: const Icon(Icons.edit_rounded),
                      label: Text('Cambiar ${estado.seleccion.length} pendientes…'),
                      onPressed: () => mostrarHojaLote(context),
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  void _tocar(Pendiente p) {
    final estado = context.read<PanelNotifier>();
    if (estado.seleccion.isNotEmpty) {
      estado.alternarSeleccion(p.tarea);
    } else {
      abrirDetalle(context, p.tarea);
    }
  }

  Widget _fila(BuildContext context, PanelNotifier estado, Pendiente p) {
    final seleccionando = estado.seleccion.isNotEmpty;
    return PendienteTile(
      pendiente: p,
      seleccionado: seleccionando ? estado.seleccion.contains(p.tarea) : null,
      onLongPress: () => context.read<PanelNotifier>().alternarSeleccion(p.tarea),
      onTap: () => _tocar(p),
    );
  }

  /// Con fecha primero (la más cercana arriba); sin fecha al final.
  static int _porFecha(Pendiente a, Pendiente b) {
    if (a.fecha == null && b.fecha == null) return a.tarea.compareTo(b.tarea);
    if (a.fecha == null) return 1;
    if (b.fecha == null) return -1;
    return a.fecha!.compareTo(b.fecha!);
  }
}

/// Botón "Agrupar: X" con menú, como el de las vistas de Notion.
class _MenuAgrupar extends StatelessWidget {
  const _MenuAgrupar({required this.actual});

  final AgruparPor actual;

  static IconData _icono(AgruparPor m) => switch (m) {
        AgruparPor.ninguno => Icons.view_list_rounded,
        AgruparPor.estado => Icons.radio_button_checked_rounded,
        AgruparPor.persona => Icons.person_outline_rounded,
        AgruparPor.local => Icons.place_outlined,
        AgruparPor.prioridad => Icons.flag_outlined,
        AgruparPor.etiqueta => Icons.sell_outlined,
        AgruparPor.fecha => Icons.event_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return PopupMenuButton<AgruparPor>(
      tooltip: 'Agrupar',
      initialValue: actual,
      position: PopupMenuPosition.under,
      onSelected: (m) => context.read<PanelNotifier>().cambiarAgrupar(m),
      itemBuilder: (_) => [
        for (final m in AgruparPor.values)
          PopupMenuItem(
            value: m,
            child: Row(
              children: [
                Icon(_icono(m), size: 18, color: m == actual ? esquema.primary : null),
                const SizedBox(width: 10),
                Expanded(child: Text(m.nombre)),
                if (m == actual) Icon(Icons.check_rounded, size: 18, color: esquema.primary),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: esquema.outlineVariant),
          color: esquema.surfaceContainerLow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_icono(actual), size: 16, color: esquema.primary),
            const SizedBox(width: 6),
            Text(
              actual == AgruparPor.ninguno ? 'Agrupar' : 'Agrupado por ${actual.nombre.toLowerCase()}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 2),
            const Icon(Icons.expand_more_rounded, size: 18),
          ],
        ),
      ),
    );
  }
}

class _CabeceraGrupo extends StatelessWidget {
  const _CabeceraGrupo({
    required this.nombre,
    required this.modo,
    required this.cantidad,
    required this.plegado,
    required this.alTocar,
  });

  final String nombre;
  final AgruparPor modo;
  final int cantidad;
  final bool plegado;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final personal = context.watch<PanelNotifier>().personal;
    final esquema = Theme.of(context).colorScheme;
    final Color color = switch (modo) {
      AgruparPor.estado => colorDeEstado(nombre.startsWith('Sin ') ? '' : nombre),
      AgruparPor.persona => colorDeGrupo(nombre, personal),
      AgruparPor.prioridad =>
        colorDePrioridad(nombre) == Colors.transparent ? const Color(0xFF94A3B8) : colorDePrioridad(nombre),
      AgruparPor.etiqueta => nombre.startsWith('#') ? colorDeEtiqueta(nombre.substring(1)) : const Color(0xFF94A3B8),
      AgruparPor.fecha => nombre == 'Vencidos'
          ? const Color(0xFFDC2626)
          : (nombre == 'Hoy' ? const Color(0xFFD97706) : const Color(0xFF64748B)),
      _ => const Color(0xFF0D9488),
    };
    return InkWell(
      onTap: alTocar,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 16, 6),
        child: Row(
          children: [
            AnimatedRotation(
              turns: plegado ? -0.25 : 0,
              duration: Medidas.duracion,
              child: Icon(Icons.expand_more_rounded, size: 20, color: esquema.onSurfaceVariant),
            ),
            const SizedBox(width: 4),
            if (modo == AgruparPor.persona && !nombre.startsWith('Sin '))
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: AvatarPersona(nombre: nombre, personal: personal, tamano: 20),
              ),
            Pildora(texto: nombre, color: color, punto: modo != AgruparPor.persona, grande: true),
            const SizedBox(width: 8),
            Text('$cantidad', style: TextStyle(color: esquema.onSurfaceVariant, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

/// La tabla necesita espacio: por debajo de este ancho se usan tarjetas.
bool _usaTabla(BuildContext context) => MediaQuery.sizeOf(context).width >= 1180;

/// Local y avance solo caben en pantallas muy anchas.
bool _columnasExtra(BuildContext context) => MediaQuery.sizeOf(context).width >= 1400;

/// Anchos de las columnas de la tabla (la tarea ocupa el resto).
abstract final class _Ancho {
  static const estado = 150.0;
  static const personas = 110.0;
  static const fecha = 120.0;
  static const prioridad = 100.0;
  static const local = 130.0;
  static const progreso = 90.0;
}

class _EncabezadoTabla extends StatelessWidget {
  const _EncabezadoTabla();

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        );
    Widget col(IconData icono, String texto, [double? ancho]) {
      final c = Row(
        children: [
          Icon(icono, size: 15, color: estilo?.color),
          const SizedBox(width: 6),
          Flexible(child: Text(texto, style: estilo, overflow: TextOverflow.ellipsis)),
        ],
      );
      return ancho == null ? Expanded(child: c) : SizedBox(width: ancho, child: c);
    }

    return Container(
      color: Theme.of(context).colorScheme.surfaceContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const SizedBox(width: 26),
          col(Icons.title_rounded, 'Tarea'),
          col(Icons.radio_button_checked_rounded, 'Estado', _Ancho.estado),
          col(Icons.people_outline_rounded, 'Personas', _Ancho.personas),
          col(Icons.event_outlined, 'Fecha', _Ancho.fecha),
          col(Icons.flag_outlined, 'Prioridad', _Ancho.prioridad),
          if (_columnasExtra(context)) ...[
            col(Icons.place_outlined, 'Local', _Ancho.local),
            col(Icons.checklist_rounded, 'Avance', _Ancho.progreso),
          ],
        ],
      ),
    );
  }
}

/// Fila de la tabla: se resalta al pasar el ratón; mantener pulsada para seleccionar.
class _FilaTabla extends StatefulWidget {
  const _FilaTabla({required this.pendiente, required this.alTocar});

  final Pendiente pendiente;
  final VoidCallback alTocar;

  @override
  State<_FilaTabla> createState() => _FilaTablaState();
}

class _FilaTablaState extends State<_FilaTabla> {
  bool _encima = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.pendiente;
    final estado = context.watch<PanelNotifier>();
    final esquema = Theme.of(context).colorScheme;
    final seleccionando = estado.seleccion.isNotEmpty;
    final marcado = estado.seleccion.contains(p.tarea);
    final compacto = estado.compacto;
    final prioridad = colorDePrioridad(p.prioridad);
    final apagado = TextStyle(color: esquema.onSurfaceVariant, fontSize: 13);

    return MouseRegion(
      onEnter: (_) => setState(() => _encima = true),
      onExit: (_) => setState(() => _encima = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        decoration: BoxDecoration(
          color: marcado
              ? esquema.primaryContainer.withAlpha(140)
              : (_encima ? esquema.surfaceContainer : Colors.transparent),
          border: Border(bottom: BorderSide(color: esquema.outlineVariant.withAlpha(150))),
        ),
        child: InkWell(
          onTap: widget.alTocar,
          onLongPress: () => estado.alternarSeleccion(p.tarea),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: compacto ? 6 : 11),
            child: Row(
              children: [
                SizedBox(
                  width: 26,
                  child: seleccionando || _encima
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: Checkbox(
                            value: marcado,
                            visualDensity: VisualDensity.compact,
                            onChanged: (_) => estado.alternarSeleccion(p.tarea),
                          ),
                        )
                      : Icon(iconoDeEstado(p.estado),
                          size: 18, color: p.estaCompletada ? const Color(0xFF16A34A) : esquema.outline),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            p.tarea,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              decoration: p.estaCompletada ? TextDecoration.lineThrough : null,
                              color: p.estaCompletada ? esquema.onSurfaceVariant : null,
                            ),
                          ),
                        ),
                        if (p.comentarios.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Contador(icono: Icons.chat_bubble_outline_rounded, valor: p.comentarios.length),
                        ],
                        for (final e in p.etiquetas.take(2)) ...[
                          const SizedBox(width: 6),
                          Pildora(texto: '#$e', color: colorDeEtiqueta(e)),
                        ],
                        if (_encima) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              border: Border.all(color: esquema.outlineVariant),
                              borderRadius: BorderRadius.circular(6),
                              color: esquema.surfaceContainerLowest,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.open_in_full_rounded, size: 12, color: esquema.onSurfaceVariant),
                                const SizedBox(width: 4),
                                Text('Abrir', style: TextStyle(fontSize: 11, color: esquema.onSurfaceVariant)),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                SizedBox(
                    width: _Ancho.estado,
                    child: Align(alignment: Alignment.centerLeft, child: PildoraEstado(p.estado))),
                SizedBox(
                  width: _Ancho.personas,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: AvataresApilados(
                      nombres: p.responsables.isEmpty ? [p.grupo] : p.responsables,
                      personal: estado.personal,
                      tamano: 24,
                    ),
                  ),
                ),
                SizedBox(
                  width: _Ancho.fecha,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: p.fecha == null ? Text('—', style: apagado) : InsigniaFecha(pendiente: p),
                  ),
                ),
                SizedBox(
                  width: _Ancho.prioridad,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: p.prioridad.isEmpty
                        ? Text('—', style: apagado)
                        : Pildora(
                            texto: p.prioridad,
                            color: prioridad == Colors.transparent ? const Color(0xFF94A3B8) : prioridad,
                            icono: Icons.flag_rounded,
                          ),
                  ),
                ),
                if (_columnasExtra(context)) ...[
                  SizedBox(
                    width: _Ancho.local,
                    child: Text(p.local.isEmpty ? '—' : p.local, overflow: TextOverflow.ellipsis, style: apagado),
                  ),
                  SizedBox(
                    width: _Ancho.progreso,
                    child: p.checklist.isEmpty
                        ? Text('—', style: apagado)
                        : Row(
                            children: [
                              Expanded(
                                child: LinearProgressIndicator(
                                  value: p.pasosHechos / p.checklist.length,
                                  minHeight: 5,
                                  borderRadius: BorderRadius.circular(4),
                                  color:
                                      p.pasosHechos == p.checklist.length ? const Color(0xFF16A34A) : esquema.primary,
                                  backgroundColor: esquema.surfaceContainerHighest,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text('${p.pasosHechos}/${p.checklist.length}', style: apagado.copyWith(fontSize: 11)),
                            ],
                          ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
