import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/theme/domain/entities/app_theme_mode.dart';
import 'package:wheelwise/features/theme/domain/usecases/set_theme_mode.dart';
import 'package:wheelwise/features/theme/presentation/bloc/theme_bloc.dart';

import '../../../../helpers/mocks.dart';

void main() {
  late MockGetThemeMode getThemeMode;
  late MockSetThemeMode setThemeMode;

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const SetThemeModeParams(AppThemeMode.system));
  });

  setUp(() {
    getThemeMode = MockGetThemeMode();
    setThemeMode = MockSetThemeMode();
  });

  ThemeBloc buildBloc() =>
      ThemeBloc(getThemeMode: getThemeMode, setThemeMode: setThemeMode);

  test('initial state is ThemeInitial with system mode', () {
    expect(buildBloc().state, const ThemeInitial());
    expect(buildBloc().state.mode, AppThemeMode.system);
  });

  group('ThemeStarted', () {
    blocTest<ThemeBloc, ThemeState>(
      'emits ThemeLoadSuccess with the saved mode',
      setUp: () =>
          when(() => getThemeMode(any()))
              .thenAnswer((_) async => const Success(AppThemeMode.dark)),
      build: buildBloc,
      act: (bloc) => bloc.add(const ThemeStarted()),
      expect: () => const [ThemeLoadSuccess(AppThemeMode.dark)],
    );

    blocTest<ThemeBloc, ThemeState>(
      'emits ThemeLoadFailure keeping the current mode when loading fails',
      setUp: () =>
          when(() => getThemeMode(any()))
              .thenAnswer((_) async => const Err(CacheFailure())),
      build: buildBloc,
      act: (bloc) => bloc.add(const ThemeStarted()),
      expect: () => const [
        ThemeLoadFailure(mode: AppThemeMode.system, failure: CacheFailure()),
      ],
    );
  });

  group('ThemeModeChanged', () {
    blocTest<ThemeBloc, ThemeState>(
      'applies the new mode and saves it',
      setUp: () =>
          when(() => setThemeMode(any()))
              .thenAnswer((_) async => const Success<void>(null)),
      build: buildBloc,
      act: (bloc) => bloc.add(const ThemeModeChanged(AppThemeMode.dark)),
      expect: () => const [ThemeLoadSuccess(AppThemeMode.dark)],
      verify: (_) => verify(
        () => setThemeMode(const SetThemeModeParams(AppThemeMode.dark)),
      ).called(1),
    );

    blocTest<ThemeBloc, ThemeState>(
      'restores the previous mode when saving fails',
      setUp: () =>
          when(() => setThemeMode(any()))
              .thenAnswer((_) async => const Err(CacheFailure())),
      build: buildBloc,
      seed: () => const ThemeLoadSuccess(AppThemeMode.light),
      act: (bloc) => bloc.add(const ThemeModeChanged(AppThemeMode.dark)),
      expect: () => const [
        ThemeLoadSuccess(AppThemeMode.dark),
        ThemeUpdateFailure(mode: AppThemeMode.light, failure: CacheFailure()),
      ],
    );

    blocTest<ThemeBloc, ThemeState>(
      'does nothing when the mode is unchanged',
      build: buildBloc,
      seed: () => const ThemeLoadSuccess(AppThemeMode.dark),
      act: (bloc) => bloc.add(const ThemeModeChanged(AppThemeMode.dark)),
      expect: () => const <ThemeState>[],
      verify: (_) => verifyNever(() => setThemeMode(any())),
    );
  });
}
