import 'package:flutter/widgets.dart';

import '../../core/errors/app_exception.dart';
import '../../domain/entities/actualizacion.dart';
import '../../domain/repositories/actualizaciones_repository.dart';

enum EstadoActualizacion { alDia, disponible, sinPermiso, descargando, instalando, error }

/// Revisa si hay una APK nueva al abrir la app y cada vez que vuelve al frente (como mucho cada 30 min),
/// y lleva la descarga y la instalación.
class ActualizacionNotifier extends ChangeNotifier {
  ActualizacionNotifier(this._repo, {DateTime Function()? reloj}) : _reloj = reloj ?? DateTime.now;

  final ActualizacionesRepository _repo;
  final DateTime Function() _reloj;
  static const intervalo = Duration(minutes: 30);

  EstadoActualizacion _estado = EstadoActualizacion.alDia;
  Actualizacion? _nueva;
  double _avance = 0;
  String? _error;
  DateTime? _ultimaBusqueda;
  bool _descartada = false;
  AppLifecycleListener? _oyente;
  String? _versionInstalada;
  bool _buscando = false;

  /// Versión de la app instalada (solo Android), para mostrarla en Ajustes.
  String? get versionInstalada => _versionInstalada;
  bool get puedeActualizarse => _repo.disponible;
  bool get buscando => _buscando;

  EstadoActualizacion get estado => _estado;
  Actualizacion? get nueva => _nueva;
  double get avance => _avance;
  String? get error => _error;

  /// Hay algo que mostrar (y no se cerró el aviso).
  bool get visible => _estado != EstadoActualizacion.alDia && !_descartada;

  /// Primera búsqueda y búsquedas al volver a la app.
  void iniciar() {
    _repo.versionInstalada().then((v) {
      _versionInstalada = v;
      notifyListeners();
    }, onError: (Object _) {});
    if (!_repo.disponible) return;
    _oyente = AppLifecycleListener(onResume: _alVolver);
    buscar(forzar: true);
  }

  Future<void> _alVolver() async {
    // Volvió del ajuste de Android: si ya dio permiso, se sigue con la descarga.
    if (_estado == EstadoActualizacion.sinPermiso && await _repo.puedeInstalar()) {
      await actualizar();
      return;
    }
    await buscar();
  }

  Future<void> buscar({bool forzar = false}) async {
    if (!_repo.disponible) return;
    if (_estado == EstadoActualizacion.descargando || _estado == EstadoActualizacion.instalando) return;
    final ahora = _reloj();
    if (!forzar && _ultimaBusqueda != null && ahora.difference(_ultimaBusqueda!) < intervalo) return;
    _ultimaBusqueda = ahora;
    _buscando = true;
    notifyListeners();
    try {
      final nueva = await _repo.buscar();
      if (nueva == null) {
        _estado = EstadoActualizacion.alDia;
      } else {
        if (nueva.build != _nueva?.build) _descartada = false;
        _nueva = nueva;
        _estado = EstadoActualizacion.disponible;
      }
    } on Object {
      // Sin internet o el sitio no responde: no se molesta; se vuelve a intentar al volver a la app.
      _ultimaBusqueda = null;
    }
    _buscando = false;
    notifyListeners();
  }

  Future<void> actualizar() async {
    final nueva = _nueva;
    if (nueva == null) return;
    _error = null;
    if (!await _repo.puedeInstalar()) {
      _estado = EstadoActualizacion.sinPermiso;
      notifyListeners();
      await _repo.pedirPermiso();
      return;
    }
    _estado = EstadoActualizacion.descargando;
    _avance = 0;
    notifyListeners();
    try {
      await _repo.descargarEInstalar(nueva, (v) {
        _avance = v;
        notifyListeners();
      });
      _estado = EstadoActualizacion.instalando;
    } on AppException catch (e) {
      _estado = EstadoActualizacion.error;
      _error = e.mensaje;
    } on Object {
      _estado = EstadoActualizacion.error;
      _error = 'No se pudo actualizar. Intenta de nuevo.';
    }
    notifyListeners();
  }

  /// Botón «Buscar actualizaciones» de Ajustes: busca ya y vuelve a mostrar el aviso aunque se hubiera cerrado.
  /// Devuelve un texto para mostrar.
  Future<String> buscarAhora() async {
    _descartada = false;
    await buscar(forzar: true);
    if (_ultimaBusqueda == null) return 'No pude buscar. Revisa tu internet.';
    final n = _nueva;
    return _estado == EstadoActualizacion.alDia || n == null
        ? 'Tienes la última versión.'
        : 'Hay una versión nueva (${n.version}): usa el aviso de arriba en la pantalla principal.';
  }

  /// La última APK publicada (para descargarla desde la web, en Ajustes).
  Future<ApkPublicada?> apkPublicada() => _repo.apkPublicada();

  Uri? direccionDe(String archivo) => _repo.direccionDe(archivo);

  /// Oculta el aviso hasta que salga otra versión.
  void descartar() {
    _descartada = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _oyente?.dispose();
    super.dispose();
  }
}
