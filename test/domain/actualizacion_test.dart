import 'package:flutter_test/flutter_test.dart';
import 'package:panel_pendientes/domain/entities/actualizacion.dart';
import 'package:panel_pendientes/domain/repositories/actualizaciones_repository.dart';
import 'package:panel_pendientes/presentation/state/actualizacion_notifier.dart';

const _manifiesto = {
  'version': '1.3.0',
  'build': 6,
  'apks': {
    'arm64-v8a': {'archivo': 'apk/Pendientes-1.3.0-arm64-v8a.apk', 'tamano': 20971520},
    'armeabi-v7a': {'archivo': 'apk/Pendientes-1.3.0-armeabi-v7a.apk', 'tamano': 18874368},
  },
};

class _Repo implements ActualizacionesRepository {
  Actualizacion? hay;
  bool permiso = true;
  bool fallaBuscar = false;
  int busquedas = 0, permisosPedidos = 0, instaladas = 0;

  @override
  bool get disponible => true;
  @override
  Future<String?> versionInstalada() async => '1.3.0 (6)';
  @override
  Future<ApkPublicada?> apkPublicada() async => null;
  @override
  Uri? direccionDe(String archivo) => Uri.parse('https://x.test/$archivo');
  @override
  Future<Actualizacion?> buscar() async {
    busquedas++;
    if (fallaBuscar) throw Exception('sin internet');
    return hay;
  }

  @override
  Future<bool> puedeInstalar() async => permiso;
  @override
  Future<void> pedirPermiso() async => permisosPedidos++;
  @override
  Future<void> descargarEInstalar(Actualizacion a, void Function(double) alAvanzar) async {
    alAvanzar(0.5);
    alAvanzar(1);
    instaladas++;
  }
}

void main() {
  group('Actualizacion.elegir', () {
    test('elige la APK de la arquitectura preferida del teléfono', () {
      final a = Actualizacion.elegir(_manifiesto, versionCode: 2005, abis: ['arm64-v8a', 'armeabi-v7a'])!;
      expect(a.archivo, 'apk/Pendientes-1.3.0-arm64-v8a.apk');
      expect(a.version, '1.3.0');
      expect(a.tamanoLegible, '20.0 MB');
    });

    test('un teléfono de 32 bits recibe la suya', () {
      final a = Actualizacion.elegir(_manifiesto, versionCode: 1005, abis: ['armeabi-v7a', 'armeabi'])!;
      expect(a.archivo, endsWith('armeabi-v7a.apk'));
    });

    test('la APK universal anterior (versionCode = build) también ve la actualización', () {
      expect(Actualizacion.elegir(_manifiesto, versionCode: 5, abis: ['arm64-v8a']), isNotNull);
    });

    test('al día o más nueva: no hay actualización', () {
      expect(Actualizacion.elegir(_manifiesto, versionCode: 2006, abis: ['arm64-v8a']), isNull);
      expect(Actualizacion.elegir(_manifiesto, versionCode: 2007, abis: ['arm64-v8a']), isNull);
    });

    test('sin APK para esa arquitectura o manifiesto roto: nada', () {
      expect(Actualizacion.elegir(_manifiesto, versionCode: 5, abis: ['x86_64']), isNull);
      expect(Actualizacion.elegir({'version': '1'}, versionCode: 5, abis: ['arm64-v8a']), isNull);
    });
  });

  group('ActualizacionNotifier', () {
    const nueva = Actualizacion(version: '1.3.0', build: 6, archivo: 'apk/x.apk', tamano: 1);

    test('avisa, descarga e instala', () async {
      final repo = _Repo()..hay = nueva;
      final n = ActualizacionNotifier(repo);
      await n.buscar(forzar: true);
      expect(n.estado, EstadoActualizacion.disponible);
      expect(n.visible, isTrue);
      await n.actualizar();
      expect(repo.instaladas, 1);
      expect(n.estado, EstadoActualizacion.instalando);
      expect(n.avance, 1);
    });

    test('sin permiso abre el ajuste de Android en vez de descargar', () async {
      final repo = _Repo()
        ..hay = nueva
        ..permiso = false;
      final n = ActualizacionNotifier(repo);
      await n.buscar(forzar: true);
      await n.actualizar();
      expect(repo.permisosPedidos, 1);
      expect(repo.instaladas, 0);
      expect(n.estado, EstadoActualizacion.sinPermiso);
    });

    test('no busca más de una vez cada 30 minutos (salvo que se fuerce)', () async {
      var ahora = DateTime(2026, 12, 1, 10);
      final repo = _Repo();
      final n = ActualizacionNotifier(repo, reloj: () => ahora);
      await n.buscar(forzar: true);
      await n.buscar();
      expect(repo.busquedas, 1);
      ahora = ahora.add(const Duration(minutes: 31));
      await n.buscar();
      expect(repo.busquedas, 2);
    });

    test('sin internet no muestra nada y vuelve a intentar la próxima vez', () async {
      final repo = _Repo()..fallaBuscar = true;
      final n = ActualizacionNotifier(repo);
      await n.buscar(forzar: true);
      expect(n.visible, isFalse);
      await n.buscar();
      expect(repo.busquedas, 2);
    });

    test('«Más tarde» oculta el aviso hasta que salga otra versión', () async {
      final repo = _Repo()..hay = nueva;
      final n = ActualizacionNotifier(repo);
      await n.buscar(forzar: true);
      n.descartar();
      expect(n.visible, isFalse);
      await n.buscar(forzar: true);
      expect(n.visible, isFalse);
      repo.hay = const Actualizacion(version: '1.4.0', build: 7, archivo: 'apk/y.apk', tamano: 1);
      await n.buscar(forzar: true);
      expect(n.visible, isTrue);
    });
  });

  group('ApkPublicada', () {
    test('lee las dos APK del manifiesto', () {
      final a = ApkPublicada.de(_manifiesto)!;
      expect(a.version, '1.3.0');
      expect(a.principal!.archivo, 'apk/Pendientes-1.3.0-arm64-v8a.apk');
      expect(a.principal!.tamanoLegible, '20.0 MB');
      expect(a.antigua!.archivo, endsWith('armeabi-v7a.apk'));
    });

    test('sin APK no hay nada que descargar', () {
      expect(ApkPublicada.de({'version': '1', 'apks': {}}), isNull);
      expect(ApkPublicada.de({'version': '1'}), isNull);
    });
  });
}
