import '../entities/panel.dart';

/// Solo lectura del panel.
abstract class PanelRepository {
  Future<Panel> obtenerPanel();
}
