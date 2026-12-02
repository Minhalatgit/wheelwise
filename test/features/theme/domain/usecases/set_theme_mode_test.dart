import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/theme/domain/entities/app_theme_mode.dart';
import 'package:wheelwise/features/theme/domain/usecases/set_theme_mode.dart';

import '../../../../helpers/mocks.dart';

void main() {
  late MockThemeRepository repository;
  late SetThemeMode useCase;

  setUp(() {
    repository = MockThemeRepository();
    useCase = SetThemeMode(repository);
  });

  test('saves the mode through the repository', () async {
    when(() => repository.setThemeMode(AppThemeMode.light))
        .thenAnswer((_) async => const Success<void>(null));

    final result = await useCase(const SetThemeModeParams(AppThemeMode.light));

    expect(result, const Success<void>(null));
    verify(() => repository.setThemeMode(AppThemeMode.light)).called(1);
  });

  test('passes failures through', () async {
    when(() => repository.setThemeMode(AppThemeMode.light))
        .thenAnswer((_) async => const Err(CacheFailure()));

    expect(
      await useCase(const SetThemeModeParams(AppThemeMode.light)),
      const Err<void>(CacheFailure()),
    );
  });
}
