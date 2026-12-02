import 'package:material_ui/material_ui.dart';

import '../../features/theme/domain/entities/app_theme_mode.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';
import 'theme_extensions.dart';

abstract final class AppTheme {
  static final ThemeData light = _build(
    AppColors.lightScheme,
    StatusColors.light,
  );

  static final ThemeData dark = _build(AppColors.darkScheme, StatusColors.dark);

  static ThemeData _build(ColorScheme scheme, StatusColors statusColors) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: AppTextStyles.textTheme,
      extensions: [statusColors],
    );
  }
}

/// Maps the domain preference to Flutter's [ThemeMode].
extension AppThemeModeX on AppThemeMode {
  ThemeMode toThemeMode() => switch (this) {
    AppThemeMode.system => ThemeMode.system,
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark => ThemeMode.dark,
  };
}
