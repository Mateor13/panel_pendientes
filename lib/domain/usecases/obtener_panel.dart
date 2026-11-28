import '../entities/panel.dart';
import '../repositories/panel_repository.dart';

class ObtenerPanel {
  const ObtenerPanel(this._repositorio);

  final PanelRepository _repositorio;

  Future<Panel> call() => _repositorio.obtenerPanel();
}
