import 'package:panel_pendientes/domain/entities/bloqueo.dart';
import 'package:panel_pendientes/domain/entities/pendiente.dart';

/// Miércoles 18 de noviembre de 2026.
final hoyDePrueba = DateTime(2026, 11, 18, 12);

Pendiente pendienteDe(
  String tarea, {
  String estado = 'En curso',
  String prioridad = 'Medio',
  String local = '',
  DateTime? fecha,
  String hora = '',
  String grupo = 'Mateo',
  List<String> involucradas = const ['Mateo'],
  List<String> etiquetas = const [],
  DateTime? ultimoCambio,
  Bloqueo? bloqueo,
}) =>
    Pendiente(
      tarea: tarea,
      estado: estado,
      responsables: involucradas,
      prioridad: prioridad,
      local: local,
      fecha: fecha,
      hora: hora,
      horaFin: '',
      notas: '',
      hoja: 'MATEO',
      grupo: grupo,
      involucradas: involucradas,
      etiquetas: etiquetas,
      ultimoCambio: ultimoCambio,
      bloqueo: bloqueo,
    );
