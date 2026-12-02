import 'package:material_ui/material_ui.dart';

/// Typography overrides. Unset styles fall back to Material 3 defaults, and
/// colors are applied per brightness by `ThemeData`.
abstract final class AppTextStyles {
  static const TextTheme textTheme = TextTheme(
    titleLarge: TextStyle(fontWeight: FontWeight.w600),
    titleMedium: TextStyle(fontWeight: FontWeight.w600),
  );
}
