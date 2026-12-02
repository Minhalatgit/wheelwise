import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/features/theme/data/datasources/theme_local_data_source.dart';
import 'package:wheelwise/features/theme/data/models/theme_mode_model.dart';

import '../../../../helpers/mocks.dart';

void main() {
  late MockSharedPreferencesAsync preferences;
  late ThemeLocalDataSourceImpl dataSource;

  setUp(() {
    preferences = MockSharedPreferencesAsync();
    dataSource = ThemeLocalDataSourceImpl(preferences);
  });

  group('getThemeMode', () {
    test('returns the stored model', () async {
      when(() => preferences.getString('theme_mode'))
          .thenAnswer((_) async => 'dark');

      expect(await dataSource.getThemeMode(), const ThemeModeModel('dark'));
    });

    test('returns null when nothing is stored', () async {
      when(() => preferences.getString('theme_mode'))
          .thenAnswer((_) async => null);

      expect(await dataSource.getThemeMode(), isNull);
    });

    test('throws CacheException when storage fails', () async {
      when(() => preferences.getString(any())).thenThrow(Exception('boom'));

      expect(dataSource.getThemeMode, throwsA(isA<CacheException>()));
    });
  });

  group('cacheThemeMode', () {
    test('writes the model value', () async {
      when(() => preferences.setString(any(), any())).thenAnswer((_) async {});

      await dataSource.cacheThemeMode(const ThemeModeModel('light'));

      verify(() => preferences.setString('theme_mode', 'light')).called(1);
    });

    test('throws CacheException when storage fails', () async {
      when(() => preferences.setString(any(), any()))
          .thenThrow(Exception('boom'));

      expect(
        () => dataSource.cacheThemeMode(const ThemeModeModel('light')),
        throwsA(isA<CacheException>()),
      );
    });
  });
}
