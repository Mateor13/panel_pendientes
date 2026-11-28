/// Última copia del panel, para poder verlo sin conexión.
abstract class PanelCache {
  Future<void> guardarPanel(String json);
  Future<String?> leerPanel();
}
