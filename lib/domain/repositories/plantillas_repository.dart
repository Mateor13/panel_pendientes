import '../entities/plantilla.dart';

abstract class PlantillasRepository {
  Future<List<Plantilla>> leer();
  Future<void> guardar(List<Plantilla> plantillas);
}
