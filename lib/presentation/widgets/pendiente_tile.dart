import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/pendiente.dart';
import '../state/panel_notifier.dart';
import '../theme/tema.dart';
import 'colores.dart';
import 'comunes.dart';

/// Fila de un pendiente: tarjeta con franja de prioridad, estado, fecha, checklist y responsables.
class PendienteTile extends StatelessWidget {
  const PendienteTile({
    super.key,
    required this.pendiente,
    required this.onTap,
    this.mostrarFecha = true,
    this.onLongPress,
    this.seleccionado,
  });

  final Pendiente pendiente;
  final VoidCallback onTap;
  final bool mostrarFecha;
  final VoidCallback? onLongPress;

  /// null = no se está seleccionando; true/false = casilla marcada o no.
  final bool? seleccionado;

  @override
  Widget build(BuildContext context) {
    final p = pendiente;
    final estado = context.watch<PanelNotifier>();
    final compacto = estado.compacto;
    final esquema = Theme.of(context).colorScheme;
    final ahora = DateTime.now();
    final marcado = seleccionado ?? false;
    final prioridad = colorDePrioridad(p.prioridad);

    final insignias = <Widget>[
      PildoraEstado(p.estado),
      if (mostrarFecha) InsigniaFecha(pendiente: p),
      if (!mostrarFecha && p.hora.isNotEmpty)
        Pildora(texto: p.hora, color: const Color(0xFF64748B), icono: Icons.schedule_rounded),
      if (p.local.isNotEmpty) Pildora(texto: p.local, color: const Color(0xFF0D9488), icono: Icons.place_outlined),
      InsigniaChecklist(pendiente: p),
      if (p.estaEstancada(ahora))
        Pildora(
            texto: '${p.diasSinCambio(ahora)} d sin cambios',
            color: const Color(0xFFD97706),
            icono: Icons.hourglass_bottom_rounded),
      if (p.estaBloqueada && (p.bloqueo?.tieneDependencia ?? false))
        Pildora(texto: 'Espera: ${p.bloqueo!.dependeDe}', color: const Color(0xFFDC2626), icono: Icons.link_rounded),
      for (final e in p.etiquetas.take(2)) Pildora(texto: '#$e', color: colorDeEtiqueta(e)),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: compacto ? 2 : 4),
      child: AnimatedContainer(
        duration: Medidas.duracion,
        decoration: BoxDecoration(
          color: marcado ? esquema.primaryContainer.withAlpha(150) : esquema.surfaceContainerLow,
          borderRadius: BorderRadius.circular(Medidas.radio - 2),
          border: Border.all(color: marcado ? esquema.primary : esquema.outlineVariant),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(Medidas.radio - 2),
            onTap: onTap,
            onLongPress: onLongPress,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 4,
                    margin: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(color: prioridad, borderRadius: BorderRadius.circular(4)),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(8, compacto ? 8 : 12, 4, compacto ? 8 : 12),
                    child: seleccionado == null
                        ? Icon(
                            iconoDeEstado(p.estado),
                            size: 20,
                            color: p.estaCompletada ? const Color(0xFF16A34A) : esquema.outline,
                          )
                        : SizedBox(
                            width: 20,
                            height: 20,
                            child: Checkbox(value: marcado, onChanged: (_) => onTap()),
                          ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(6, compacto ? 8 : 11, 8, compacto ? 8 : 11),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            p.tarea,
                            maxLines: compacto ? 1 : 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  decoration: p.estaCompletada ? TextDecoration.lineThrough : null,
                                  color: p.estaCompletada ? esquema.onSurfaceVariant : null,
                                ),
                          ),
                          if (!compacto) ...[
                            const SizedBox(height: 6),
                            Wrap(spacing: 5, runSpacing: 5, children: insignias),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (compacto) ...[InsigniaFecha(pendiente: p, conHora: false), const SizedBox(width: 8)],
                        if (p.comentarios.isNotEmpty) ...[
                          Contador(icono: Icons.chat_bubble_outline_rounded, valor: p.comentarios.length),
                          const SizedBox(width: 10),
                        ],
                        AvataresApilados(
                          nombres: p.responsables.isEmpty ? [p.grupo] : p.responsables,
                          personal: estado.personal,
                          tamano: compacto ? 22 : 26,
                        ),
                      ],
                    ),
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
