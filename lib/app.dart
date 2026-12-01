import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'presentation/pages/home_page.dart';
import 'presentation/pages/inicio_page.dart';
import 'presentation/state/ajustes_notifier.dart';
import 'presentation/theme/tema.dart';
import 'presentation/widgets/pantalla_carga.dart';

class PanelApp extends StatelessWidget {
  const PanelApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ajustes = context.watch<AjustesNotifier>();
    return MaterialApp(
      title: 'Pendientes',
      debugShowCheckedModeBanner: false,
      theme: temaClaro(),
      darkTheme: temaOscuro(),
      themeMode: ThemeMode.system,
      locale: const Locale('es', 'ES'),
      supportedLocales: const [Locale('es', 'ES')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: !ajustes.listo
            ? const PantallaCarga(texto: 'Abriendo…')
            : !ajustes.configurado
                ? const SinConfiguracionPage()
                : ajustes.necesitaClave
                    ? const ClavePage()
                    : ajustes.yo == null
                        ? const InicioPage()
                        : const HomePage(),
      ),
    );
  }
}
