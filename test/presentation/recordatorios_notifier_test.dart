import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/domain/entities/recordatorio.dart';
import 'package:panel_pendientes/domain/repositories/recordatorios_repository.dart';
import 'package:panel_pendientes/presentation/state/recordatorios_notifier.dart';

import '../support/pendientes_de_prueba.dart';

class _Notificador implements Notificador {
  _Notificador({this.permiso = true});

  final bool permiso;
  final programaciones = <List<Recordatorio>>[];

  @override
  bool get disponible => true;

  @override
  Future<bool> pedirPermiso() async => permiso;

  @override
  Future<void> programar(List<Recordatorio> recordatorios) async => programaciones.add(recordatorios);
}

class _Prefs implements PreferenciasRecordatorio {
  AjusteRecordatorio guardado = const AjusteRecordatorio();

  @override
  Future<AjusteRecordatorio> leerRecordatorio() async => guardado;

  @override
  Future<void> guardarRecordatorio(AjusteRecordatorio ajuste) async => guardado = ajuste;
}

void main() {
  final pendientes = [pendienteDe('Llamar al DJ', fecha: DateTime(2026, 11, 20), hora: '17:00')];

  test('al activar programa los avisos; al cambiar la antelación los rehace; al apagar los quita', () async {
    final n = _Notificador(), prefs = _Prefs();
    final r = RecordatoriosNotifier(n, prefs, reloj: () => hoyDePrueba);
    await r.cargar();
    r.sincronizar(pendientes, 'Mateo');
    await pumpEventQueue();
    expect(n.programaciones.single, isEmpty); // apagado: nada

    expect(await r.cambiar(r.ajuste.copyWith(activo: true)), isNull);
    await pumpEventQueue();
    expect(n.programaciones.last.single.cuando, DateTime(2026, 11, 19, 17));
    expect(r.programados, 1);
    expect(prefs.guardado.activo, isTrue);

    await r.cambiar(r.ajuste.copyWith(antelacion: const Duration(hours: 1)));
    await pumpEventQueue();
    expect(n.programaciones.last.single.cuando, DateTime(2026, 11, 20, 16));

    await r.cambiar(r.ajuste.copyWith(activo: false));
    await pumpEventQueue();
    expect(n.programaciones.last, isEmpty);
  });

  test('sin permiso queda apagado y explica por qué', () async {
    final n = _Notificador(permiso: false), prefs = _Prefs();
    final r = RecordatoriosNotifier(n, prefs, reloj: () => hoyDePrueba);
    await r.cargar();
    expect(await r.cambiar(r.ajuste.copyWith(activo: true)), contains('permiso'));
    expect(r.ajuste.activo, isFalse);
    expect(prefs.guardado.activo, isFalse);
  });

  test('si nada cambió no vuelve a programar', () async {
    final n = _Notificador(), prefs = _Prefs()..guardado = const AjusteRecordatorio(activo: true);
    final r = RecordatoriosNotifier(n, prefs, reloj: () => hoyDePrueba);
    await r.cargar();
    r.sincronizar(pendientes, 'Mateo');
    await pumpEventQueue();
    r.sincronizar([...pendientes], 'Mateo'); // otra lista, mismos avisos
    await pumpEventQueue();
    expect(n.programaciones, hasLength(1));
  });
}
