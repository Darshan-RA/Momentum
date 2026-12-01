import 'package:flutter/material.dart';

import 'design_tokens.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light => energyPlayground;

  static ThemeData get energyPlayground {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: DesignTokens.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: DesignTokens.primary,
          onPrimary: Colors.white,
          secondary: DesignTokens.focus,
          onSecondary: Colors.white,
          tertiary: DesignTokens.success,
          onTertiary: Colors.white,
          error: DesignTokens.motivation,
          surface: DesignTokens.canvas,
          surfaceContainer: DesignTokens.secondaryCanvas,
          surfaceContainerHigh: Colors.white,
          onSurface: DesignTokens.ink,
          onSurfaceVariant: DesignTokens.secondaryInk,
          outlineVariant: DesignTokens.outline,
        );
    return _build(scheme, Colors.white);
  }

  static ThemeData get dark {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: DesignTokens.forest,
          brightness: Brightness.dark,
        ).copyWith(
          primary: DesignTokens.growth,
          onPrimary: DesignTokens.darkOnPrimary,
          secondary: DesignTokens.growth,
          onSecondary: DesignTokens.darkOnPrimary,
          surface: DesignTokens.darkCanvas,
          onSurface: DesignTokens.darkInk,
        );
    return _build(scheme, DesignTokens.darkSurface);
  }

  static ThemeData get universe => cosmic(0xff7c5cff, 0xff0b1020);

  static ThemeData cosmic(int seed, int background) => _build(
    ColorScheme.fromSeed(
      seedColor: Color(seed),
      brightness: Brightness.dark,
    ).copyWith(
      primary: Color(seed),
      onPrimary: const Color(0xff080b15),
      secondary: const Color(0xff38bdf8),
      tertiary: const Color(0xff3ddc97),
      error: const Color(0xffff6b6b),
      surface: Color(background),
      surfaceContainer: const Color(0xff111827),
      surfaceContainerHigh: const Color(0xff141a2e),
      onSurface: const Color(0xfff5f7fa),
      onSurfaceVariant: const Color(0xff9aa4b2),
      outlineVariant: const Color(0xff2a2f45),
    ),
    background == 0xff000000
        ? const Color(0xff111111)
        : const Color(0xff141a2e),
  );

  static ThemeData palette(int seed, int background) {
    final scheme = ColorScheme.fromSeed(
      seedColor: Color(seed),
    ).copyWith(surface: Color(background));
    return _build(scheme, Colors.white);
  }

  static ThemeData _build(ColorScheme scheme, Color cardColor) {
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.button),
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Plus Jakarta Sans',
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: 64,
          fontWeight: FontWeight.w700,
        ),
        headlineMedium: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: 32,
          fontWeight: FontWeight.w800,
        ),
        headlineSmall: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: 24,
          fontWeight: FontWeight.w700,
        ),
        titleLarge: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: 24,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(fontSize: 16),
        bodyMedium: TextStyle(fontSize: 15),
        bodySmall: TextStyle(fontSize: 13),
        labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: cardColor.withValues(alpha: 0.96),
        shadowColor: scheme.primary.withValues(alpha: 0.12),
        elevation: scheme.brightness == Brightness.light ? 4 : 2,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: buttonShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.brightness == Brightness.dark
              ? scheme.onSurface
              : scheme.primary,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.brightness == Brightness.dark
              ? scheme.onSurface
              : scheme.primary,
          minimumSize: const Size(48, 52),
          shape: buttonShape,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        indicatorColor: scheme.primary.withValues(alpha: 0.16),
        height: 72,
        elevation: 8,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontSize: 11, color: scheme.onSurface),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.button),
        ),
      ),
    );
  }
}
