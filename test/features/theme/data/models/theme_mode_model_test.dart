import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/theme/data/models/theme_mode_model.dart';
import 'package:wheelwise/features/theme/domain/entities/app_theme_mode.dart';

void main() {
  group('ThemeModeModel', () {
    test('round-trips every AppThemeMode', () {
      for (final mode in AppThemeMode.values) {
        expect(ThemeModeModel.fromEntity(mode).toEntity(), mode);
      }
    });

    test('stores the enum name', () {
      expect(ThemeModeModel.fromEntity(AppThemeMode.dark).value, 'dark');
    });

    test('falls back to system for an unknown stored value', () {
      expect(const ThemeModeModel('purple').toEntity(), AppThemeMode.system);
    });
  });
}
