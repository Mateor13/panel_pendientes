import 'package:app_links/app_links.dart';

import '../../domain/repositories/fuente_enlaces.dart';

class FuenteEnlacesImpl implements FuenteEnlaces {
  FuenteEnlacesImpl([AppLinks? enlaces]) : _enlaces = enlaces ?? AppLinks();

  final AppLinks _enlaces;

  @override
  Future<Uri?> inicial() => _enlaces.getInitialLink();

  @override
  Stream<Uri> get nuevos => _enlaces.uriLinkStream;
}
