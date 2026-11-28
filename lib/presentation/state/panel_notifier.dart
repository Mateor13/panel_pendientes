import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../domain/entities/filtro_pendientes.dart';
import '../../domain/entities/nuevo_pendiente.dart';
import '../../domain/entities/panel.dart';
import '../../domain/entities/pendiente.dart';
import '../../domain/entities/persona.dart';
import '../../domain/entities/personal.dart';
import '../../domain/repositories/ajustes_repository.dart';
import '../../domain/usecases/agregar_pendiente.dart';
import '../../domain/usecases/agregar_persona.dart';
import '../../domain/usecases/alternar_paso.dart';
import '../../domain/usecases/cambiar_estado.dart';
import '../../domain/usecases/comentar_pendiente.dart';
import '../../domain/usecases/obtener_panel.dart';
import '../../domain/usecases/quitar_persona.dart';
import '../../domain/usecases/reprogramar_pendiente.dart';

/// Estado de las pantallas. Solo coordina casos de uso; no conoce HTTP ni almacenamiento.
class PanelNotifier extends ChangeNotifier {
  PanelNotifier({
    required ObtenerPanel obtenerPanel,
    required AgregarPendiente agregarPendiente,
    required CambiarEstado cambiarEstado,
    required ReprogramarPendiente reprogramar,
    required AlternarPaso alternarPaso,
    required ComentarPendiente comentar,
    required AgregarPersona agregarPersona,
    required QuitarPersona quitarPersona,
    required AjustesRepository ajustes,
  })  : _obtenerPanel = obtenerPanel,
        _agregarPendiente = agregarPendiente,
        _cambiarEstado = cambiarEstado,
        _reprogramar = reprogramar,
        _alternarPaso = alternarPaso,
        _comentar = comentar,
        _agregarPersona = agregarPersona,
        _quitarPersona = quitarPersona,
        _ajustes = ajustes;

  final ObtenerPanel _obtenerPanel;
  final AgregarPendiente _agregarPendiente;
  final CambiarEstado _cambiarEstado;
  final ReprogramarPendiente _reprogramar;
  final AlternarPaso _alternarPaso;
  final ComentarPendiente _comentar;
  final AgregarPersona _agregarPersona;
  final QuitarPersona _quitarPersona;
  final AjustesRepository _ajustes;

  Panel? _panel;
  bool _cargando = false;
  String? _error;
  /// null = ver a todos; si no, el nombre de la persona.
  String? _filtro;

  /// Filtros compartidos: la agenda y la lista leen y escriben este mismo objeto.
  FiltroPendientes _criterios = FiltroPendientes.inicial;

  Panel? get panel => _panel;
  bool get cargando => _cargando;
  String? get error => _error;
  String? get filtro => _filtro;
  FiltroPendientes get criterios => _criterios;
  Personal get personal => _panel?.personal ?? Personal.base;

  /// Pendientes que pasan el filtro de persona.
  List<Pendiente> get visibles {
    final todos = _panel?.pendientes ?? const <Pendiente>[];
    final quien = _filtro;
    if (quien == null) return todos;
    return todos.where((p) => p.perteneceA(quien)).toList();
  }

  /// Pendientes que pasan persona y criterios. En el tablero se ignora el estado.
  List<Pendiente> filtrados({bool ignorarEstado = false, DateTime? hoy}) =>
      _criterios.filtrar(visibles, hoy ?? DateTime.now(), ignorarEstado: ignorarEstado);

  void cambiarCriterios(FiltroPendientes nuevos) {
    _criterios = nuevos;
    notifyListeners();
  }

  void limpiarCriterios() => cambiarCriterios(FiltroPendientes.inicial);

  /// Valores que existen en el panel, para llenar las opciones de los filtros.
  List<String> get localesDisponibles =>
      {for (final p in _panel?.pendientes ?? const <Pendiente>[]) if (p.local.isNotEmpty) p.local}.toList()..sort();
  List<String> get etiquetasDisponibles =>
      {for (final p in _panel?.pendientes ?? const <Pendiente>[]) ...p.etiquetas}.toList()..sort();

  void cambiarFiltro(String? f) {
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
      if (_filtro != null && !personal.nombres.contains(_filtro)) _filtro = null;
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

  /// Agrega o quita personal y recarga el panel. Devuelve el mensaje de error, o null si salió bien.
  Future<String?> agregarPersona(String nombre, String correo) async {
    try {
      await _agregarPersona(nombre, correo: correo);
      await cargar();
      return null;
    } on AppException catch (e) {
      return e.mensaje;
    }
  }

  Future<String?> quitarPersona(Persona persona) async {
    try {
      await _quitarPersona(persona);
      await cargar();
      return null;
    } on AppException catch (e) {
      return e.mensaje;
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
