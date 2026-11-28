/// De dónde llegan los enlaces que abren la app o la mueven a otra pantalla.
abstract class FuenteEnlaces {
  /// El enlace con el que se abrió la app, si lo hubo.
  Future<Uri?> inicial();

  /// Enlaces que llegan con la app ya abierta.
  Stream<Uri> get nuevos;
}
