import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/theme/domain/entities/app_theme_mode.dart';
import 'package:wheelwise/features/theme/domain/usecases/get_theme_mode.dart';

import '../../../../helpers/mocks.dart';

void main() {
  late MockThemeRepository repository;
  late GetThemeMode useCase;

  setUp(() {
    repository = MockThemeRepository();
    useCase = GetThemeMode(repository);
  });

  test('returns the mode from the repository', () async {
    when(() => repository.getThemeMode())
        .thenAnswer((_) async => const Success(AppThemeMode.dark));

    expect(await useCase(const NoParams()), const Success(AppThemeMode.dark));
    verify(() => repository.getThemeMode()).called(1);
  });

  test('passes failures through', () async {
    when(() => repository.getThemeMode())
        .thenAnswer((_) async => const Err(CacheFailure()));

    expect(
      await useCase(const NoParams()),
      const Err<AppThemeMode>(CacheFailure()),
    );
  });
}
