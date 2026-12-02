import 'package:material_ui/material_ui.dart';

/// Color palette. The only place raw color values may appear.
abstract final class AppColors {
  /// Brand seed color; Material 3 derives both color schemes from it.
  static const Color seed = Color(0xFF1565C0);

  static final ColorScheme lightScheme = ColorScheme.fromSeed(seedColor: seed);

  static final ColorScheme darkScheme = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: Brightness.dark,
  );

  static const Color successLight = Color(0xFF2E7D32);
  static const Color onSuccessLight = Color(0xFFFFFFFF);
  static const Color warningLight = Color(0xFFED6C02);
  static const Color onWarningLight = Color(0xFFFFFFFF);

  static const Color successDark = Color(0xFF81C784);
  static const Color onSuccessDark = Color(0xFF003909);
  static const Color warningDark = Color(0xFFFFB74D);
  static const Color onWarningDark = Color(0xFF4A2800);
}
