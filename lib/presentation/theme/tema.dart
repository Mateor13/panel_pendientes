import 'package:flutter/material.dart';

/// Medidas y radios compartidos por todas las pantallas.
abstract final class Medidas {
  static const radio = 14.0;
  static const radioChico = 8.0;
  static const anchoAmplio = 900.0;
  static const anchoMaximoContenido = 1200.0;
  static const duracion = Duration(milliseconds: 220);
}

/// ¿Hay espacio para el diseño de escritorio (menú lateral, paneles a los lados)?
bool esAmplio(BuildContext context) => MediaQuery.sizeOf(context).width >= Medidas.anchoAmplio;

const _semilla = Color(0xFF4F46E5);

/// Degradado de marca: legible con texto blanco en modo claro y oscuro.
const degradadoMarca = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF4F46E5), Color(0xFF9333EA)],
);

ThemeData temaClaro() => _tema(Brightness.light);
ThemeData temaOscuro() => _tema(Brightness.dark);

ThemeData _tema(Brightness brillo) {
  final oscuro = brillo == Brightness.dark;
  final base = ColorScheme.fromSeed(seedColor: _semilla, brightness: brillo);
  final esquema = base.copyWith(
    surface: oscuro ? const Color(0xFF15161A) : const Color(0xFFF7F7F9),
    surfaceContainerLowest: oscuro ? const Color(0xFF0F1013) : Colors.white,
    surfaceContainerLow: oscuro ? const Color(0xFF1C1D22) : Colors.white,
    surfaceContainer: oscuro ? const Color(0xFF22232A) : const Color(0xFFF0F0F4),
    surfaceContainerHigh: oscuro ? const Color(0xFF2A2B33) : const Color(0xFFE9E9EF),
    surfaceContainerHighest: oscuro ? const Color(0xFF32333C) : const Color(0xFFE2E2EA),
    outlineVariant: oscuro ? const Color(0xFF34353D) : const Color(0xFFE4E4EA),
  );
  final texto = ThemeData(brightness: brillo).textTheme.apply(
        bodyColor: esquema.onSurface,
        displayColor: esquema.onSurface,
      );
  final borde = OutlineInputBorder(
    borderRadius: BorderRadius.circular(Medidas.radioChico + 2),
    borderSide: BorderSide(color: esquema.outlineVariant),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brillo,
    colorScheme: esquema,
    scaffoldBackgroundColor: esquema.surface,
    visualDensity: VisualDensity.standard,
    splashFactory: InkSparkle.splashFactory,
    textTheme: texto.copyWith(
      headlineMedium: texto.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.8),
      headlineSmall: texto.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      titleLarge: texto.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
      titleMedium: texto.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: texto.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      labelSmall: texto.labelSmall?.copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.4),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: esquema.surface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: texto.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.4),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: esquema.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Medidas.radio),
        side: BorderSide(color: esquema.outlineVariant),
      ),
    ),
    dividerTheme: DividerThemeData(color: esquema.outlineVariant, space: 1, thickness: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: esquema.surfaceContainerLow,
      border: borde,
      enabledBorder: borde,
      focusedBorder: borde.copyWith(borderSide: BorderSide(color: esquema.primary, width: 1.6)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      side: BorderSide(color: esquema.outlineVariant),
      backgroundColor: esquema.surfaceContainerLow,
      selectedColor: esquema.primaryContainer,
      labelStyle: texto.labelLarge,
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 4),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Medidas.radioChico + 2)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 46),
        side: BorderSide(color: esquema.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Medidas.radioChico + 2)),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: esquema.primary,
      foregroundColor: esquema.onPrimary,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: esquema.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      indicatorColor: esquema.primaryContainer,
      height: 68,
      labelTextStyle: WidgetStatePropertyAll(texto.labelSmall),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: esquema.surfaceContainerLow,
      indicatorColor: esquema.primaryContainer,
      selectedLabelTextStyle: texto.labelLarge?.copyWith(fontWeight: FontWeight.w700, color: esquema.onSurface),
      unselectedLabelTextStyle: texto.labelLarge?.copyWith(color: esquema.onSurfaceVariant),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        side: BorderSide(color: esquema.outlineVariant),
        selectedBackgroundColor: esquema.primaryContainer,
        visualDensity: VisualDensity.compact,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: esquema.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: esquema.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: esquema.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Medidas.radio),
        side: BorderSide(color: esquema.outlineVariant),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      // Colores fijos: en web/oscuro el aviso salía blanco y el texto no se leía.
      backgroundColor: oscuro ? const Color(0xFF2A2B33) : const Color(0xFF1F2026),
      contentTextStyle: texto.bodyMedium?.copyWith(color: Colors.white),
      actionTextColor: const Color(0xFFA5B4FC),
      closeIconColor: Colors.white70,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Medidas.radioChico + 2)),
    ),
    listTileTheme: const ListTileThemeData(contentPadding: EdgeInsets.symmetric(horizontal: 16)),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
      },
    ),
  );
}
