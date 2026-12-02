import 'package:flutter/material.dart';

/// Tema Material 3. Color semilla: guinda institucional.
class AppTheme {
  const AppTheme._();

  static const Color _semilla = Color(0xFF8C1D2F);

  static ThemeData claro() => _base(ColorScheme.fromSeed(seedColor: _semilla));

  static ThemeData oscuro() =>
      _base(ColorScheme.fromSeed(seedColor: _semilla, brightness: Brightness.dark));

  static ThemeData _base(ColorScheme esquema) => ThemeData(
        colorScheme: esquema,
        useMaterial3: true,
        appBarTheme: const AppBarTheme(centerTitle: false),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: esquema.surfaceContainerLow,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      );
}

/// Colores asociados a cada área temática.
Color colorDeArea(String area, ColorScheme esquema) {
  switch (area.toLowerCase()) {
    case 'inteligencia artificial':
      return Colors.indigo;
    case 'ingeniería de software':
      return Colors.teal;
    case 'ciberseguridad':
      return Colors.red.shade700;
    case 'computación gráfica':
      return Colors.deepOrange;
    case 'sistemas distribuidos':
      return Colors.blueGrey;
    default:
      return esquema.primary;
  }
}

IconData iconoDeArea(String area) {
  switch (area.toLowerCase()) {
    case 'inteligencia artificial':
      return Icons.psychology_outlined;
    case 'ingeniería de software':
      return Icons.code;
    case 'ciberseguridad':
      return Icons.security;
    case 'computación gráfica':
      return Icons.view_in_ar_outlined;
    case 'sistemas distribuidos':
      return Icons.cloud_outlined;
    default:
      return Icons.school_outlined;
  }
}
