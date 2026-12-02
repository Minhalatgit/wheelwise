import 'package:get_it/get_it.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/theme/data/datasources/theme_local_data_source.dart';
import '../../features/theme/data/repositories/theme_repository_impl.dart';
import '../../features/theme/domain/repositories/theme_repository.dart';
import '../../features/theme/domain/usecases/get_theme_mode.dart';
import '../../features/theme/domain/usecases/set_theme_mode.dart';
import '../../features/theme/presentation/bloc/theme_bloc.dart';
import '../media/data/datasources/image_picker_data_source.dart';
import '../media/data/repositories/media_repository_impl.dart';
import '../media/domain/repositories/media_repository.dart';
import '../media/domain/usecases/pick_image.dart';

/// The service locator. Only `main_*.dart`, `core/di/` and `app/` may use it.
final GetIt getIt = GetIt.instance;

/// Initializes external services and registers every dependency.
///
/// This is the composition root: the only place concrete implementations
/// are wired to their interfaces. Each feature registers only inside its own
/// `_initX()` function, so parallel branches don't edit the same lines.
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
    ..registerLazySingleton<SharedPreferencesAsync>(SharedPreferencesAsync.new)
    ..registerLazySingleton<ImagePicker>(ImagePicker.new);

  _initMedia();
  _initTheme();
  _initAuth();
  _initProfile();
  _initVehicles();
  _initFuel();
  _initExpenses();
  _initOilChange();
  _initNotifications();
  _initHome();
  _initHelp();
  _initAccount();
}

void _initMedia() {
  getIt
    ..registerLazySingleton<ImagePickerDataSource>(
      () => ImagePickerDataSourceImpl(getIt()),
    )
    ..registerLazySingleton<MediaRepository>(() => MediaRepositoryImpl(getIt()))
    ..registerLazySingleton(() => PickImage(getIt()));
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

/// Auth: email/password, verify email, forgot password.
void _initAuth() {}

/// Profile, edit profile, avatar.
void _initProfile() {}

/// Vehicles and the default vehicle.
void _initVehicles() {}

/// Fuel log and fuel average.
void _initFuel() {}

/// Expenses and receipts.
void _initExpenses() {}

/// Oil change and its reminders.
void _initOilChange() {}

/// Notifications inbox.
void _initNotifications() {}

/// Home dashboard.
void _initHome() {}

/// FAQs and contact support.
void _initHelp() {}

/// Delete account.
void _initAccount() {}
