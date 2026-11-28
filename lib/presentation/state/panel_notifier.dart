import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../domain/entities/nuevo_pendiente.dart';
import '../../domain/entities/panel.dart';
import '../../domain/entities/pendiente.dart';
import '../../domain/entities/persona.dart';
import '../../domain/repositories/ajustes_repository.dart';
import '../../domain/usecases/agregar_pendiente.dart';
import '../../domain/usecases/alternar_paso.dart';
import '../../domain/usecases/cambiar_estado.dart';
import '../../domain/usecases/comentar_pendiente.dart';
import '../../domain/usecases/obtener_panel.dart';
import '../../domain/usecases/reprogramar_pendiente.dart';

/// Quién se ve en las pantallas.
enum FiltroPersona { ambos, mateo, joss }

/// Estado de las pantallas. Solo coordina casos de uso; no conoce HTTP ni almacenamiento.
class PanelNotifier extends ChangeNotifier {
  PanelNotifier({
    required ObtenerPanel obtenerPanel,
    required AgregarPendiente agregarPendiente,
    required CambiarEstado cambiarEstado,
    required ReprogramarPendiente reprogramar,
    required AlternarPaso alternarPaso,
    required ComentarPendiente comentar,
    required AjustesRepository ajustes,
  })  : _obtenerPanel = obtenerPanel,
        _agregarPendiente = agregarPendiente,
        _cambiarEstado = cambiarEstado,
        _reprogramar = reprogramar,
        _alternarPaso = alternarPaso,
        _comentar = comentar,
        _ajustes = ajustes;

  final ObtenerPanel _obtenerPanel;
  final AgregarPendiente _agregarPendiente;
  final CambiarEstado _cambiarEstado;
  final ReprogramarPendiente _reprogramar;
  final AlternarPaso _alternarPaso;
  final ComentarPendiente _comentar;
  final AjustesRepository _ajustes;

  Panel? _panel;
  bool _cargando = false;
  String? _error;
  FiltroPersona _filtro = FiltroPersona.ambos;

  Panel? get panel => _panel;
  bool get cargando => _cargando;
  String? get error => _error;
  FiltroPersona get filtro => _filtro;

  /// Pendientes que pasan el filtro de persona.
  List<Pendiente> get visibles {
    final todos = _panel?.pendientes ?? const <Pendiente>[];
    switch (_filtro) {
      case FiltroPersona.ambos:
        return todos;
      case FiltroPersona.mateo:
        return todos.where((p) => p.perteneceA(Persona.mateo)).toList();
      case FiltroPersona.joss:
        return todos.where((p) => p.perteneceA(Persona.joss)).toList();
    }
  }

  void cambiarFiltro(FiltroPersona f) {
    _filtro = f;
    notifyListeners();
  }

  void limpiarError() {
    _error = null;
    notifyListeners();
  }

  Future<Persona> _actor() async => (await _ajustes.leer())?.yo ?? Persona.mateo;

  Future<void> cargar() async {
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      _panel = await _obtenerPanel();
    } on AppException catch (e) {
      _error = e.mensaje;
    }
    _cargando = false;
    notifyListeners();
  }

  /// Aplica el cambio en pantalla enseguida y lo confirma con el servidor; si falla, vuelve a cargar.
  Future<void> _optimista(String tarea, Pendiente Function(Pendiente) cambio, Future<void> Function() remoto) async {
    final actual = _panel;
    if (actual != null) {
      _panel = actual.conPendientes([
        for (final p in actual.pendientes) p.tarea == tarea ? cambio(p) : p,
      ]);
      notifyListeners();
    }
    try {
      await remoto();
    } on AppException catch (e) {
      _error = e.mensaje;
      await cargar();
    }
  }

  Future<void> cambiarEstado(Pendiente p, String estado) async {
    final actor = await _actor();
    await _optimista(p.tarea, (x) => x.copyWith(estado: estado), () => _cambiarEstado(p.tarea, estado, actor));
  }

  Future<void> reprogramar(Pendiente p, DateTime fecha) async {
    final actor = await _actor();
    await _optimista(p.tarea, (x) => x.copyWith(fecha: fecha), () => _reprogramar(p.tarea, fecha, actor));
  }

  Future<void> alternarPaso(Pendiente p, int indice) async {
    final actor = await _actor();
    final nueva = [
      for (var i = 0; i < p.checklist.length; i++)
        i == indice ? p.checklist[i].copyWith(hecho: !p.checklist[i].hecho) : p.checklist[i],
    ];
    await _optimista(p.tarea, (x) => x.copyWith(checklist: nueva), () => _alternarPaso(p, indice, actor));
  }

  Future<void> comentar(Pendiente p, String texto) async {
    try {
      await _comentar(p.tarea, texto, await _actor());
      await cargar();
    } on AppException catch (e) {
      _error = e.mensaje;
      notifyListeners();
    }
  }

  /// Devuelve true si se creó.
  Future<bool> agregar(NuevoPendiente nuevo) async {
    try {
      await _agregarPendiente(nuevo, await _actor());
      await cargar();
      return true;
    } on AppException catch (e) {
      _error = e.mensaje;
      notifyListeners();
      return false;
    }
  }

  /// Busca la versión actual de un pendiente (por si cambió mientras se veía el detalle).
  Pendiente? actual(String tarea) {
    for (final p in _panel?.pendientes ?? const <Pendiente>[]) {
      if (p.tarea == tarea) return p;
    }
    return null;
  }
}
