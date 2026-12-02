import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/theme/data/models/theme_mode_model.dart';
import 'package:wheelwise/features/theme/data/repositories/theme_repository_impl.dart';
import 'package:wheelwise/features/theme/domain/entities/app_theme_mode.dart';

import '../../../../helpers/mocks.dart';

void main() {
  late MockThemeLocalDataSource localDataSource;
  late ThemeRepositoryImpl repository;

  setUpAll(() => registerFallbackValue(const ThemeModeModel('system')));

  setUp(() {
    localDataSource = MockThemeLocalDataSource();
    repository = ThemeRepositoryImpl(localDataSource);
  });

  group('getThemeMode', () {
    test('returns the stored mode as an entity', () async {
      when(() => localDataSource.getThemeMode())
          .thenAnswer((_) async => const ThemeModeModel('dark'));

      expect(await repository.getThemeMode(), const Success(AppThemeMode.dark));
    });

    test('defaults to system when nothing is stored', () async {
      when(() => localDataSource.getThemeMode()).thenAnswer((_) async => null);

      expect(
        await repository.getThemeMode(),
        const Success(AppThemeMode.system),
      );
    });

    test('maps CacheException to CacheFailure', () async {
      when(() => localDataSource.getThemeMode())
          .thenThrow(const CacheException('read failed'));

      expect(
        await repository.getThemeMode(),
        const Err<AppThemeMode>(CacheFailure('read failed')),
      );
    });
  });

  group('setThemeMode', () {
    test('saves the mode as a model', () async {
      when(() => localDataSource.cacheThemeMode(any()))
          .thenAnswer((_) async {});

      final result = await repository.setThemeMode(AppThemeMode.light);

      expect(result, const Success<void>(null));
      verify(
        () => localDataSource.cacheThemeMode(const ThemeModeModel('light')),
      ).called(1);
    });

    test('maps CacheException to CacheFailure', () async {
      when(() => localDataSource.cacheThemeMode(any()))
          .thenThrow(const CacheException('write failed'));

      expect(
        await repository.setThemeMode(AppThemeMode.light),
        const Err<void>(CacheFailure('write failed')),
      );
    });
  });
}
