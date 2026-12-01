import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../domain/entities/avisos_correo.dart';
import '../../domain/entities/cambios_pendiente.dart';
import '../../domain/entities/checklist_item.dart';
import '../../domain/entities/configuracion.dart';
import '../../domain/entities/filtro_pendientes.dart';
import '../../domain/entities/nuevo_pendiente.dart';
import '../../domain/entities/panel.dart';
import '../../domain/entities/pendiente.dart';
import '../../domain/entities/persona.dart';
import '../../domain/entities/personal.dart';
import '../../domain/entities/plantilla.dart';
import '../../domain/repositories/ajustes_repository.dart';
import '../../domain/repositories/apariencia_repository.dart';
import '../../domain/repositories/configuracion_repository.dart';
import '../../domain/repositories/plantillas_repository.dart';
import '../../domain/usecases/actualizar_pendiente.dart';
import '../../domain/usecases/agrupar_pendientes.dart';
import '../../domain/usecases/agregar_pendiente.dart';
import '../../domain/usecases/agregar_persona.dart';
import '../../domain/usecases/alternar_paso.dart';
import '../../domain/usecases/calcular_metricas.dart';
import '../../domain/usecases/calcular_resumen_hoy.dart';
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
    required ActualizarPendiente actualizar,
    required PlantillasRepository plantillas,
    required AparienciaRepository apariencia,
    ConfiguracionRepository? configuracion,
  })  : _configuracion = configuracion,
         _obtenerPanel = obtenerPanel,
        _agregarPendiente = agregarPendiente,
        _cambiarEstado = cambiarEstado,
        _reprogramar = reprogramar,
        _alternarPaso = alternarPaso,
        _comentar = comentar,
        _agregarPersona = agregarPersona,
        _quitarPersona = quitarPersona,
        _ajustes = ajustes,
        _actualizar = actualizar,
        _plantillasRepo = plantillas,
        _apariencia = apariencia;

  final ObtenerPanel _obtenerPanel;
  final AgregarPendiente _agregarPendiente;
  final CambiarEstado _cambiarEstado;
  final ReprogramarPendiente _reprogramar;
  final AlternarPaso _alternarPaso;
  final ComentarPendiente _comentar;
  final AgregarPersona _agregarPersona;
  final QuitarPersona _quitarPersona;
  final AjustesRepository _ajustes;
  final ActualizarPendiente _actualizar;
  final PlantillasRepository _plantillasRepo;
  final AparienciaRepository _apariencia;
  final ConfiguracionRepository? _configuracion;

  Panel? _panel;
  bool _cargando = false;
  String? _error;

  /// null = ver a todos; si no, el nombre de la persona.
  String? _filtro;

  /// Filtros compartidos: la agenda y la lista leen y escriben este mismo objeto.
  FiltroPendientes _criterios = FiltroPendientes.inicial;

  List<Plantilla> _plantillas = const [];
  bool _compacto = false;
  bool _columnasPorPersona = false;
  AgruparPor _agruparPor = AgruparPor.ninguno;
  final Set<String> _seleccion = {};

  List<Plantilla> get plantillas => _plantillas;
  bool get compacto => _compacto;
  bool get columnasPorPersona => _columnasPorPersona;
  AgruparPor get agruparPor => _agruparPor;
  Set<String> get seleccion => Set.unmodifiable(_seleccion);
  bool get mostrandoCopia => _panel?.desdeCache ?? false;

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
      {for (final p in _panel?.pendientes ?? const <Pendiente>[]) ...p.locales}.toList()..sort();
  List<String> get etiquetasDisponibles =>
      {for (final p in _panel?.pendientes ?? const <Pendiente>[]) ...p.etiquetas}.toList()..sort();

  void cambiarFiltro(String? f) {
    _filtro = f;
    notifyListeners();
  }

  /// Lo de hoy para la persona elegida; la carga del equipo cuenta a todos.
  /// Métricas del panel sobre lo visible (respeta el filtro de persona).
  Metricas get metricas =>
      calcularMetricas(visibles, DateTime.now(), estados: _panel?.configuracion.opciones.estados ?? const []);

  ResumenHoy get resumenHoy => calcularResumenHoy(visibles, _panel?.pendientes ?? const [], DateTime.now(), personal);

  Future<void> cargarPreferencias() async {
    _plantillas = await _plantillasRepo.leer();
    _compacto = await _apariencia.leerCompacto();
    notifyListeners();
  }

  Future<void> alternarCompacto() async {
    _compacto = !_compacto;
    notifyListeners();
    await _apariencia.guardarCompacto(_compacto);
  }

  void cambiarColumnas({required bool porPersona}) {
    _columnasPorPersona = porPersona;
    notifyListeners();
  }

  void cambiarAgrupar(AgruparPor modo) {
    _agruparPor = modo;
    notifyListeners();
  }

  // ---- Plantillas ----

  /// Devuelve un mensaje de error, o null si se guardó. Si ya existe una con ese nombre, la reemplaza.
  Future<String?> guardarPlantilla(Plantilla nueva) async {
    final otras = _plantillas.where((p) => p.nombre.toLowerCase() != nueva.nombre.toLowerCase()).toList();
    if (otras.length >= Plantilla.maximo) return 'Máximo ${Plantilla.maximo} plantillas. Borra una.';
    _plantillas = [...otras, nueva];
    notifyListeners();
    await _plantillasRepo.guardar(_plantillas);
    return null;
  }

  Future<void> borrarPlantilla(String nombre) async {
    _plantillas = _plantillas.where((p) => p.nombre != nombre).toList();
    notifyListeners();
    await _plantillasRepo.guardar(_plantillas);
  }

  // ---- Selección y cambios en lote ----

  void alternarSeleccion(String tarea) {
    if (!_seleccion.remove(tarea)) _seleccion.add(tarea);
    notifyListeners();
  }

  void seleccionarTodos(Iterable<Pendiente> lista) {
    _seleccion
      ..clear()
      ..addAll(lista.map((p) => p.tarea));
    notifyListeners();
  }

  void limpiarSeleccion() {
    _seleccion.clear();
    notifyListeners();
  }

  /// Aplica los mismos cambios a todo lo seleccionado. Omite lo que la pestaña del pendiente no admite
  /// (por ejemplo un estado que no existe ahí). Devuelve un resumen para mostrar.
  Future<String> aplicarLote(CambiosPendiente cambios) async {
    final actor = await _actor();
    final config = _panel?.configuracion;
    var hechos = 0, omitidos = 0, fallos = 0;
    for (final tarea in _seleccion.toList()) {
      final p = actual(tarea);
      if (p == null) continue;
      final op = config == null ? null : (config.hojas[p.hoja] ?? config.opciones);
      if (op != null &&
          ((cambios.estado != null && !op.estados.contains(cambios.estado)) ||
              (cambios.prioridad != null && !op.prioridades.contains(cambios.prioridad)))) {
        omitidos++;
        continue;
      }
      try {
        await _actualizar(tarea, cambios, actor);
        hechos++;
      } on AppException {
        fallos++;
      }
    }
    _seleccion.clear();
    await cargar();
    return '$hechos actualizados'
        '${omitidos > 0 ? ', $omitidos omitidos (su pestaña no admite ese valor)' : ''}'
        '${fallos > 0 ? ', $fallos con error' : ''}.';
  }

  void limpiarError() {
    _error = null;
    notifyListeners();
  }

  Future<Persona> _actor() async => (await _ajustes.leerYo()) ?? Persona.mateo;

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
      // cargar() borra el error: se vuelve a poner después para que se vea.
      await cargar();
      _error = e.mensaje;
      notifyListeners();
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

  /// Cambia cualquier campo de un pendiente. Devuelve el nombre con el que queda (cambia si se renombró).
  Future<String> editar(Pendiente p, CambiosPendiente cambios) async {
    if (cambios.vacio) return p.tarea;
    final nombre = cambios.tarea?.trim();
    if (nombre != null && nombre.isEmpty) {
      _error = 'El nombre de la tarea no puede quedar vacío.';
      notifyListeners();
      return p.tarea;
    }
    final actor = await _actor();
    var ok = true;
    await _optimista(p.tarea, (x) => cambios.aplicarA(x, personal), () async {
      try {
        await _actualizar(p.tarea, cambios, actor);
      } on AppException {
        ok = false;
        rethrow;
      }
    });
    return ok && nombre != null ? nombre : p.tarea;
  }

  // ---- Configuración compartida (opciones y avisos por correo) ----

  ConfiguracionRepository get _config =>
      _configuracion ?? (throw const AppException('Esta versión no puede cambiar la configuración.'));

  /// Opciones agregadas desde Ajustes (se pueden quitar); las demás son fijas de la hoja.
  OpcionesHoja get opcionesExtra => _panel?.configuracion.extras ?? OpcionesHoja.vacias;

  /// Devuelve el mensaje de error, o null si se guardó.
  Future<String?> guardarOpciones(OpcionesHoja extras) async {
    try {
      await _config.guardarOpciones(extras);
      await cargar();
      return null;
    } on AppException catch (e) {
      return _sinAccion(e.mensaje);
    }
  }

  Future<AvisosCorreo> leerAvisos() => _config.leerAvisos();

  Future<AvisosCorreo> guardarAvisos(AvisosCorreo avisos) => _config.guardarAvisos(avisos);

  Future<int> enviarResumenSemanal() => _config.enviarResumenSemanal();

  /// "Acción no válida" significa que el Apps Script de la hoja aún es la versión anterior.
  static String _sinAccion(String mensaje) => mensaje == 'Acción no válida.'
      ? 'El panel de la hoja aún no tiene esta función: pega la nueva versión de code.gs y vuelve a implementarlo.'
      : mensaje;

  static String explicarError(Object e) => e is AppException ? _sinAccion(e.mensaje) : 'Algo salió mal.';

  /// Cambia los locales (uno o varios) de un pendiente.
  Future<void> cambiarLocales(Pendiente p, List<String> locales) async {
    final actor = await _actor();
    await _optimista(p.tarea, (x) => x.copyWith(local: unirLocales(locales)),
        () => _actualizar(p.tarea, CambiosPendiente(locales: locales), actor));
  }

  /// Reemplaza la checklist completa (agregar, quitar o renombrar pasos).
  Future<void> cambiarChecklist(Pendiente p, List<ChecklistItem> pasos) async {
    final actor = await _actor();
    await _optimista(p.tarea, (x) => x.copyWith(checklist: pasos),
        () => _actualizar(p.tarea, CambiosPendiente(checklist: pasos), actor));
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
