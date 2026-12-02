import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/app/theme/theme_extensions.dart';
import 'package:wheelwise/features/theme/domain/entities/app_theme_mode.dart';

void main() {
  group('AppTheme', () {
    test('light and dark themes have matching brightness', () {
      expect(AppTheme.light.colorScheme.brightness, Brightness.light);
      expect(AppTheme.dark.colorScheme.brightness, Brightness.dark);
    });

    test('both themes provide StatusColors', () {
      expect(AppTheme.light.extension<StatusColors>(), StatusColors.light);
      expect(AppTheme.dark.extension<StatusColors>(), StatusColors.dark);
    });
  });

  test('AppThemeMode maps to ThemeMode', () {
    expect(AppThemeMode.system.toThemeMode(), ThemeMode.system);
    expect(AppThemeMode.light.toThemeMode(), ThemeMode.light);
    expect(AppThemeMode.dark.toThemeMode(), ThemeMode.dark);
  });
}
