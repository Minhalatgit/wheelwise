import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/theme/data/datasources/theme_local_data_source.dart';
import '../../features/theme/data/repositories/theme_repository_impl.dart';
import '../../features/theme/domain/repositories/theme_repository.dart';
import '../../features/theme/domain/usecases/get_theme_mode.dart';
import '../../features/theme/domain/usecases/set_theme_mode.dart';
import '../../features/theme/presentation/bloc/theme_bloc.dart';

/// The service locator. Only `main_*.dart`, `core/di/` and `app/` may use it.
final GetIt getIt = GetIt.instance;

/// Initializes external services and registers every dependency.
///
/// This is the composition root: the only place concrete implementations
/// are wired to their interfaces.
Future<void> configureDependencies({
  required String supabaseUrl,
  required String supabasePublishableKey,
}) async {
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
  );

  getIt
    ..registerLazySingleton<SupabaseClient>(() => Supabase.instance.client)
    ..registerLazySingleton<SharedPreferencesAsync>(SharedPreferencesAsync.new);

  _initTheme();
}

void _initTheme() {
  getIt
    // Data sources
    ..registerLazySingleton<ThemeLocalDataSource>(
      () => ThemeLocalDataSourceImpl(getIt()),
    )
    // Repositories
    ..registerLazySingleton<ThemeRepository>(() => ThemeRepositoryImpl(getIt()))
    // Use cases
    ..registerLazySingleton(() => GetThemeMode(getIt()))
    ..registerLazySingleton(() => SetThemeMode(getIt()))
    // Blocs
    ..registerFactory(
      () => ThemeBloc(getThemeMode: getIt(), setThemeMode: getIt()),
    );
}
