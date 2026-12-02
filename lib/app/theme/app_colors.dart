import 'package:material_ui/material_ui.dart';

/// Color palette. The only place raw color values may appear.
///
/// The light palette comes from the prototype (`prototype/Wheelwise-Prototype.html`):
/// near-black ink for text and primary buttons, a warm off-white page, white
/// cards and a green accent. The dark palette is derived from it with the
/// same roles, inverted surfaces and a lighter green for contrast.
abstract final class AppColors {
  static const ColorScheme lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF14181C),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE3E6E2),
    onPrimaryContainer: Color(0xFF14181C),
    secondary: Color(0xFF1E7A4C),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE6F3EC),
    onSecondaryContainer: Color(0xFF0F4D2F),
    tertiary: Color(0xFF3D454C),
    onTertiary: Color(0xFFFFFFFF),
    error: Color(0xFFB42318),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFDECEA),
    onErrorContainer: Color(0xFF7A1A12),
    surface: Color(0xFFF5F6F4),
    onSurface: Color(0xFF14181C),
    onSurfaceVariant: Color(0xFF5B636B),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFFFFFFF),
    surfaceContainer: Color(0xFFEEF0EC),
    surfaceContainerHigh: Color(0xFFE9ECE5),
    surfaceContainerHighest: Color(0xFFE3E6E2),
    outline: Color(0xFFD5D9D4),
    outlineVariant: Color(0xFFE3E6E2),
    inverseSurface: Color(0xFF14181C),
    onInverseSurface: Color(0xFFF5F6F4),
    inversePrimary: Color(0xFFEEF0EC),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
  );

  static const ColorScheme darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFEEF0EC),
    onPrimary: Color(0xFF14181C),
    primaryContainer: Color(0xFF2A3036),
    onPrimaryContainer: Color(0xFFEEF0EC),
    secondary: Color(0xFF4CC38A),
    onSecondary: Color(0xFF00391F),
    secondaryContainer: Color(0xFF133A28),
    onSecondaryContainer: Color(0xFFA8E5C6),
    tertiary: Color(0xFFB8BEC4),
    onTertiary: Color(0xFF14181C),
    error: Color(0xFFF97066),
    onError: Color(0xFF3D0702),
    errorContainer: Color(0xFF4A1410),
    onErrorContainer: Color(0xFFFDECEA),
    surface: Color(0xFF0F1215),
    onSurface: Color(0xFFEEF0EC),
    onSurfaceVariant: Color(0xFF9AA1A7),
    surfaceContainerLowest: Color(0xFF0B0E10),
    surfaceContainerLow: Color(0xFF171B1F),
    surfaceContainer: Color(0xFF1D2226),
    surfaceContainerHigh: Color(0xFF23292E),
    surfaceContainerHighest: Color(0xFF2A3036),
    outline: Color(0xFF3D454C),
    outlineVariant: Color(0xFF2A3036),
    inverseSurface: Color(0xFFEEF0EC),
    onInverseSurface: Color(0xFF14181C),
    inversePrimary: Color(0xFF14181C),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
  );

  static const Color successLight = Color(0xFF1E7A4C);
  static const Color onSuccessLight = Color(0xFFFFFFFF);
  static const Color successContainerLight = Color(0xFFE6F3EC);
  static const Color warningLight = Color(0xFFF2A900);
  static const Color onWarningLight = Color(0xFF14181C);
  static const Color warningContainerLight = Color(0xFFFFF1CC);

  static const Color successDark = Color(0xFF4CC38A);
  static const Color onSuccessDark = Color(0xFF00391F);
  static const Color successContainerDark = Color(0xFF133A28);
  static const Color warningDark = Color(0xFFF5C04A);
  static const Color onWarningDark = Color(0xFF2A1F00);
  static const Color warningContainerDark = Color(0xFF3A2E0A);
}
