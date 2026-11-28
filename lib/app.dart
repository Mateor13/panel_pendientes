import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'presentation/pages/ajustes_page.dart';
import 'presentation/pages/home_page.dart';
import 'presentation/state/ajustes_notifier.dart';

class PanelApp extends StatelessWidget {
  const PanelApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ajustes = context.watch<AjustesNotifier>();
    return MaterialApp(
      title: 'Pendientes',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF2563EB), useMaterial3: true),
      locale: const Locale('es', 'ES'),
      supportedLocales: const [Locale('es', 'ES')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: !ajustes.listo
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : (ajustes.conexion == null ? const AjustesPage() : const HomePage()),
    );
  }
}
