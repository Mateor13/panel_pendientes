import 'package:flutter/material.dart';

import '../../core/utils/fechas.dart';
import '../../domain/entities/pendiente.dart';
import '../../domain/entities/personal.dart';
import '../theme/tema.dart';
import 'colores.dart';

/// Círculo con la inicial de una persona, en su color.
class AvatarPersona extends StatelessWidget {
  const AvatarPersona({super.key, required this.nombre, required this.personal, this.tamano = 24});

  final String nombre;
  final Personal personal;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final color = colorDeGrupo(nombre, personal);
    final inicial = nombre.trim().isEmpty ? '?' : nombre.trim().characters.first.toUpperCase();
    return Tooltip(
      message: nombre,
      child: Container(
        width: tamano,
        height: tamano,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(color, Colors.white, 0.15)!, color],
          ),
          border: Border.all(color: Theme.of(context).colorScheme.surfaceContainerLow, width: 1.5),
        ),
        child: Text(
          inicial,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: tamano * 0.45, height: 1),
        ),
      ),
    );
  }
}

/// Avatares superpuestos, como en las tarjetas de Trello.
class AvataresApilados extends StatelessWidget {
  const AvataresApilados({super.key, required this.nombres, required this.personal, this.tamano = 24, this.maximo = 3});

  final List<String> nombres;
  final Personal personal;
  final double tamano;
  final int maximo;

  @override
  Widget build(BuildContext context) {
    if (nombres.isEmpty) return const SizedBox.shrink();
    final visibles = nombres.take(maximo).toList();
    final resto = nombres.length - visibles.length;
    final paso = tamano * 0.68;
    final ancho = tamano + paso * (visibles.length - 1 + (resto > 0 ? 1 : 0));
    return SizedBox(
      width: ancho,
      height: tamano,
      child: Stack(
        children: [
          for (var i = 0; i < visibles.length; i++)
            Positioned(left: i * paso, child: AvatarPersona(nombre: visibles[i], personal: personal, tamano: tamano)),
          if (resto > 0)
            Positioned(
              left: visibles.length * paso,
              child: Container(
                width: tamano,
                height: tamano,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  border: Border.all(color: Theme.of(context).colorScheme.surfaceContainerLow, width: 1.5),
                ),
                child: Text('+$resto', style: TextStyle(fontSize: tamano * 0.38, fontWeight: FontWeight.w700)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Pastilla de color con texto (estado, prioridad, etiqueta).
class Pildora extends StatelessWidget {
  const Pildora(
      {super.key, required this.texto, required this.color, this.icono, this.punto = false, this.grande = false});

  final String texto;
  final Color color;
  final IconData? icono;

  /// Muestra un punto de color antes del texto (estilo Notion).
  final bool punto;
  final bool grande;

  @override
  Widget build(BuildContext context) {
    final fg = textoSobreSuave(context, color);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: grande ? 10 : 7, vertical: grande ? 5 : 2.5),
      decoration: BoxDecoration(color: fondoSuave(context, color), borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[Icon(icono, size: grande ? 15 : 12, color: fg), const SizedBox(width: 4)],
          if (punto && icono == null) ...[
            Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              texto,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontSize: grande ? 13 : 11.5, fontWeight: FontWeight.w600, height: 1.2),
            ),
          ),
        ],
      ),
    );
  }
}

class PildoraEstado extends StatelessWidget {
  const PildoraEstado(this.estado, {super.key, this.grande = false});

  final String estado;
  final bool grande;

  @override
  Widget build(BuildContext context) => Pildora(
        texto: estado.isEmpty ? 'Sin estado' : estado,
        color: colorDeEstado(estado),
        punto: true,
        grande: grande,
      );
}

/// Texto corto de una fecha: Hoy, Mañana, Ayer o "2 dic".
String fechaAmigable(DateTime fecha, {DateTime? hoy}) {
  final h = soloDia(hoy ?? DateTime.now());
  final d = soloDia(fecha).difference(h).inDays;
  if (d == 0) return 'Hoy';
  if (d == 1) return 'Mañana';
  if (d == -1) return 'Ayer';
  return fecha.year == h.year ? fechaCorta(fecha) : '${fechaCorta(fecha)} ${fecha.year}';
}

/// Fecha de vencimiento como en Trello: roja si venció, ámbar si es hoy, verde si ya se completó.
class InsigniaFecha extends StatelessWidget {
  const InsigniaFecha({super.key, required this.pendiente, this.conHora = true});

  final Pendiente pendiente;
  final bool conHora;

  @override
  Widget build(BuildContext context) {
    final p = pendiente;
    final f = p.fecha;
    if (f == null) return const SizedBox.shrink();
    final ahora = DateTime.now();
    final Color color;
    if (p.estaCompletada) {
      color = const Color(0xFF16A34A);
    } else if (p.estaVencida(ahora)) {
      color = const Color(0xFFDC2626);
    } else if (mismoDia(f, ahora)) {
      color = const Color(0xFFD97706);
    } else {
      color = const Color(0xFF64748B);
    }
    final texto = [fechaAmigable(f, hoy: ahora), if (conHora && p.hora.isNotEmpty) p.hora].join(' · ');
    return Pildora(
      texto: texto,
      color: color,
      icono: p.estaCompletada ? Icons.check_rounded : Icons.schedule_rounded,
    );
  }
}

/// Progreso del checklist: "2/5" con ícono, verde al terminar.
class InsigniaChecklist extends StatelessWidget {
  const InsigniaChecklist({super.key, required this.pendiente});

  final Pendiente pendiente;

  @override
  Widget build(BuildContext context) {
    final p = pendiente;
    if (p.checklist.isEmpty) return const SizedBox.shrink();
    final listo = p.pasosHechos == p.checklist.length;
    return Pildora(
      texto: '${p.pasosHechos}/${p.checklist.length}',
      icono: Icons.checklist_rounded,
      color: listo ? const Color(0xFF16A34A) : const Color(0xFF64748B),
    );
  }
}

/// Pequeño ícono con número (comentarios, etc.).
class Contador extends StatelessWidget {
  const Contador({super.key, required this.icono, required this.valor});

  final IconData icono;
  final int valor;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 14, color: color),
        const SizedBox(width: 3),
        Text('$valor', style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

/// Mensaje para pantallas o columnas vacías.
class Vacio extends StatelessWidget {
  const Vacio({super.key, required this.icono, required this.titulo, this.detalle, this.accion});

  final IconData icono;
  final String titulo;
  final String? detalle;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    // Desplazable por si el hueco es bajo (p. ej. la agenda bajo el calendario en el teléfono).
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Aparecer(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: esquema.primaryContainer.withAlpha(140), shape: BoxShape.circle),
                child: Icon(icono, size: 34, color: esquema.primary),
              ),
              const SizedBox(height: 16),
              Text(titulo, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
              if (detalle != null) ...[
                const SizedBox(height: 6),
                Text(detalle!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: esquema.onSurfaceVariant)),
              ],
              if (accion != null) ...[const SizedBox(height: 16), accion!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Título pequeño en mayúsculas, como los encabezados de sección de Notion.
class TituloSeccion extends StatelessWidget {
  const TituloSeccion(this.texto, {super.key, this.color, this.cantidad, this.icono, this.trailing});

  final String texto;
  final Color? color;
  final int? cantidad;
  final IconData? icono;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      children: [
        if (icono != null) ...[Icon(icono, size: 16, color: c), const SizedBox(width: 6)],
        Flexible(
          // Con algo a la derecha, el título ocupa el resto para empujarlo al borde.
          fit: trailing == null ? FlexFit.loose : FlexFit.tight,
          child: Text(
            texto.toUpperCase(),
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: c, letterSpacing: 0.8, fontWeight: FontWeight.w800),
          ),
        ),
        if (cantidad != null) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(color: c.withAlpha(30), borderRadius: BorderRadius.circular(8)),
            child: Text('$cantidad', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c)),
          ),
        ],
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}

/// Entrada suave: aparece desplazándose hacia arriba. [retraso] permite escalonar listas.
class Aparecer extends StatelessWidget {
  const Aparecer({super.key, required this.child, this.retraso = 0});

  final Widget child;

  /// Posición en la lista; cada una entra un poco después (hasta 8).
  final int retraso;

  @override
  Widget build(BuildContext context) {
    final ms = 260 + 40 * retraso.clamp(0, 8);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOutCubic,
      builder: (context, t, hijo) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 12 * (1 - t)), child: hijo),
      ),
      child: child,
    );
  }
}

/// Limita el ancho del contenido en pantallas grandes y lo centra.
class Centrado extends StatelessWidget {
  const Centrado({super.key, required this.child, this.ancho = Medidas.anchoMaximoContenido});

  final Widget child;
  final double ancho;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: ancho), child: child),
      );
}
