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

    test('both themes provide AppSpacing', () {
      expect(AppTheme.light.extension<AppSpacing>(), AppSpacing.standard);
      expect(AppTheme.dark.extension<AppSpacing>(), AppSpacing.standard);
    });

    test('snackbars float in both themes', () {
      expect(AppTheme.light.snackBarTheme.behavior, SnackBarBehavior.floating);
      expect(AppTheme.dark.snackBarTheme.behavior, SnackBarBehavior.floating);
    });

    test('text on surfaces has enough contrast in both themes', () {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        final scheme = theme.colorScheme;
        expect(
          _contrast(scheme.onSurface, scheme.surface),
          greaterThanOrEqualTo(7),
        );
        expect(
          _contrast(scheme.onSurfaceVariant, scheme.surfaceContainerLow),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrast(scheme.onPrimary, scheme.primary),
          greaterThanOrEqualTo(7),
        );
      }
    });
  });

  group('AppSpacing', () {
    test('lerp interpolates every value', () {
      const a = AppSpacing(xs: 0, sm: 0, md: 0, lg: 0, xl: 0);
      const b = AppSpacing(xs: 4, sm: 8, md: 16, lg: 24, xl: 32);
      final mid = a.lerp(b, 0.5);
      expect(
        [mid.xs, mid.sm, mid.md, mid.lg, mid.xl],
        [2.0, 4.0, 8.0, 12.0, 16.0],
      );
    });

    test('copyWith replaces only given values', () {
      final copy = AppSpacing.standard.copyWith(md: 20);
      expect(copy.md, 20);
      expect(copy.sm, AppSpacing.standard.sm);
    });
  });

  test('AppThemeMode maps to ThemeMode', () {
    expect(AppThemeMode.system.toThemeMode(), ThemeMode.system);
    expect(AppThemeMode.light.toThemeMode(), ThemeMode.light);
    expect(AppThemeMode.dark.toThemeMode(), ThemeMode.dark);
  });
}

/// WCAG contrast ratio between two colors.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}
