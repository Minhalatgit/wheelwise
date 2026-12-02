import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wheelwise/features/theme/data/datasources/theme_local_data_source.dart';
import 'package:wheelwise/features/theme/domain/repositories/theme_repository.dart';
import 'package:wheelwise/features/theme/domain/usecases/get_theme_mode.dart';
import 'package:wheelwise/features/theme/domain/usecases/set_theme_mode.dart';
import 'package:wheelwise/features/theme/presentation/bloc/theme_bloc.dart';

// External
class MockSharedPreferencesAsync extends Mock
    implements SharedPreferencesAsync {}

// Theme
class MockThemeLocalDataSource extends Mock implements ThemeLocalDataSource {}

class MockThemeRepository extends Mock implements ThemeRepository {}

class MockGetThemeMode extends Mock implements GetThemeMode {}

class MockSetThemeMode extends Mock implements SetThemeMode {}

class MockThemeBloc extends MockBloc<ThemeEvent, ThemeState>
    implements ThemeBloc {}
