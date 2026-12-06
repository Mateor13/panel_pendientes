import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/nuevo_pendiente.dart';
import '../../domain/entities/persona.dart';
import '../../domain/repositories/reconocimiento_voz.dart';
import '../../domain/usecases/interpretar_dictado.dart';
import '../navegacion.dart';
import '../state/ajustes_notifier.dart';
import '../state/panel_notifier.dart';
import '../theme/tema.dart';
import 'colores.dart';
import 'comunes.dart';

/// Agendar por voz: escucha una frase («Llamar al DJ mañana a las 5 de la tarde para Joss»),
/// muestra lo que entendió y abre el formulario ya relleno para confirmar.
/// [dia] se usa si en la frase no se dice ninguna fecha (p. ej. desde el día elegido en el calendario).
Future<void> agendarPorVoz(BuildContext context, {DateTime? dia}) async {
  final nuevo = await showModalBottomSheet<NuevoPendiente>(
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (_) => _HojaVoz(dia: dia),
  );
  if (nuevo != null && context.mounted) abrirFormulario(context, inicial: nuevo);
}

class _HojaVoz extends StatefulWidget {
  const _HojaVoz({this.dia});

  final DateTime? dia;

  @override
  State<_HojaVoz> createState() => _HojaVozState();
}

class _HojaVozState extends State<_HojaVoz> {
  final _texto = TextEditingController();
  late final ReconocimientoVoz _voz;
  bool _escuchando = false;
  bool _disponible = true;
  double _nivel = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _voz = context.read<ReconocimientoVoz>();
    _texto.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _escuchar());
  }

  @override
  void dispose() {
    _voz.detener();
    _texto.dispose();
    super.dispose();
  }

  Future<void> _escuchar() async {
    if (_escuchando) {
      await _voz.detener();
      if (mounted) setState(() => _escuchando = false);
      return;
    }
    final ok = await _voz.preparar();
    if (!mounted) return;
    if (!ok) {
      setState(() => _disponible = false);
      return;
    }
    setState(() {
      _escuchando = true;
      _disponible = true;
      _error = null;
    });
    await _voz.escuchar(
      alTexto: (t, _) {
        if (!mounted) return;
        _texto.value = TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
      },
      // El nivel llega en decibelios aproximados (-2 a 10); se lleva a 0..1.
      alNivel: (n) {
        if (mounted) setState(() => _nivel = ((n + 2) / 12).clamp(0.0, 1.0));
      },
      alTerminar: () {
        if (mounted) {
          setState(() {
            _escuchando = false;
            _nivel = 0;
          });
        }
      },
      // Si ya se entendió algo, no hace falta decir que hubo silencio al final.
      alError: (m) {
        if (mounted && _texto.text.trim().isEmpty) setState(() => _error = m);
      },
    );
  }

  ResultadoDictado _entendido() {
    final panel = context.read<PanelNotifier>();
    return interpretarDictado(
      _texto.text,
      DateTime.now(),
      personas: panel.personal.nombres,
      yo: context.read<AjustesNotifier>().yo?.nombre,
      locales: panel.listas.locales,
    );
  }

  /// La opción de prioridad del panel que corresponde a lo dicho («Alta», «Medio», «Bajo»…).
  static String _prioridadDe(PrioridadDictado p, List<String> opciones) {
    final inicio = switch (p) {
      PrioridadDictado.alta => ['alt', 'urg'],
      PrioridadDictado.media => ['med', 'nor'],
      PrioridadDictado.baja => ['baj'],
      PrioridadDictado.ninguna => <String>[],
    };
    for (final i in inicio) {
      for (final o in opciones) {
        if (o.toLowerCase().startsWith(i)) return o;
      }
    }
    return '';
  }

  void _continuar() {
    final r = _entendido();
    if (r.tarea.isEmpty) return;
    final notifier = context.read<PanelNotifier>();
    final yo = context.read<AjustesNotifier>().yo ?? notifier.personal.personas.first;
    Navigator.of(context).pop(NuevoPendiente(
      tarea: r.tarea,
      estado: '',
      prioridad: _prioridadDe(r.prioridad, notifier.listas.prioridades),
      responsables: r.personas.isEmpty ? [yo] : [for (final n in r.personas) Persona(n)],
      locales: r.locales,
      fecha: r.fecha ?? widget.dia,
      hora: r.hora,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final personal = context.watch<PanelNotifier>().personal;
    final r = _entendido();
    final fecha = r.fecha ?? widget.dia;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Agendar por voz', style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(
            !_disponible
                ? 'El reconocimiento de voz no está disponible aquí (o falta el permiso del micrófono). '
                    'Escribe la frase.'
                : _error ?? (_escuchando ? 'Te escucho…' : 'Toca el micrófono para hablar'),
            textAlign: TextAlign.center,
            style: TextStyle(color: _disponible && _error == null ? esquema.onSurfaceVariant : esquema.error),
          ),
          const SizedBox(height: 18),
          Center(child: _Microfono(escuchando: _escuchando, nivel: _nivel, alTocar: _escuchar, activo: _disponible)),
          const SizedBox(height: 18),
          TextField(
            controller: _texto,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            onTap: () {
              if (_escuchando) _escuchar(); // al escribir, deja de escuchar
            },
            decoration: const InputDecoration(
              hintText: 'Ej.: «Llamar al DJ mañana a las 5 de la tarde para Joss»',
            ),
          ),
          const SizedBox(height: 12),
          AnimatedSize(
            duration: Medidas.duracion,
            child: r.tarea.isEmpty
                ? Text(
                    'Puedes decir el día («mañana», «el viernes», «el 3 de diciembre», «en una hora»), la hora '
                    '(«a las 10 y media», «de 3 a 5 de la tarde»), para quién («para Joss», «para mí»), '
                    'el local («en el local Aqua») y si es urgente o sin prisa.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
                  )
                : Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: esquema.surfaceContainer,
                      borderRadius: BorderRadius.circular(Medidas.radio),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TituloSeccion('Entendí', icono: Icons.auto_awesome_rounded, color: esquema.primary),
                        const SizedBox(height: 8),
                        Text(r.tarea, style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Pildora(
                              texto: fecha == null ? 'Sin fecha' : fechaAmigable(fecha),
                              icono: Icons.event_rounded,
                              color: fecha == null ? const Color(0xFF94A3B8) : esquema.primary,
                              grande: true,
                            ),
                            if (r.hora.isNotEmpty)
                              Pildora(
                                  texto: r.hora, icono: Icons.schedule_rounded, color: esquema.primary, grande: true),
                            if (r.prioridad != PrioridadDictado.ninguna)
                              Pildora(
                                texto: switch (r.prioridad) {
                                  PrioridadDictado.alta => 'Urgente',
                                  PrioridadDictado.media => 'Prioridad media',
                                  _ => 'Sin prisa',
                                },
                                icono: Icons.flag_rounded,
                                color: colorDePrioridad(switch (r.prioridad) {
                                  PrioridadDictado.alta => 'alta',
                                  PrioridadDictado.media => 'medio',
                                  _ => 'bajo',
                                }),
                                grande: true,
                              ),
                            for (final l in r.locales)
                              Pildora(texto: l, icono: Icons.place_outlined, color: esquema.tertiary, grande: true),
                            for (final n in r.personas)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AvatarPersona(nombre: n, personal: personal, tamano: 22),
                                  const SizedBox(width: 4),
                                  Text(n, style: const TextStyle(fontWeight: FontWeight.w600)),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: r.tarea.isEmpty ? null : _continuar,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Continuar'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Botón de micrófono con anillos que laten con el volumen de la voz.
class _Microfono extends StatelessWidget {
  const _Microfono({required this.escuchando, required this.nivel, required this.alTocar, required this.activo});

  final bool escuchando;
  final double nivel;
  final VoidCallback alTocar;
  final bool activo;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final anillo = escuchando ? 1 + 0.35 * nivel : 1.0;
    return SizedBox(
      width: 120,
      height: 120,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedScale(
            scale: escuchando ? anillo + 0.25 : 0.8,
            duration: const Duration(milliseconds: 160),
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF4F46E5).withAlpha(28)),
            ),
          ),
          AnimatedScale(
            scale: escuchando ? anillo : 0.8,
            duration: const Duration(milliseconds: 120),
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF4F46E5).withAlpha(46)),
            ),
          ),
          Material(
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: Ink(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: activo ? degradadoMarca : null,
                color: activo ? null : esquema.surfaceContainerHighest,
              ),
              child: InkWell(
                onTap: activo ? alTocar : null,
                child: Icon(
                  escuchando ? Icons.stop_rounded : (activo ? Icons.mic_rounded : Icons.mic_off_rounded),
                  color: activo ? Colors.white : esquema.onSurfaceVariant,
                  size: 34,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
