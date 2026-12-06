import 'dart:developer';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geocoding/geocoding.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get_it/get_it.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../links/data/datasources/link_launcher_data_source.dart';
import '../links/data/repositories/link_repository_impl.dart';
import '../links/domain/entities/app_link.dart';
import '../links/domain/repositories/link_repository.dart';
import '../links/domain/usecases/open_link.dart';
import '../links/presentation/bloc/link_bloc.dart';
import '../../features/account/data/datasources/account_remote_data_source.dart';
import '../../features/account/data/repositories/account_repository_impl.dart';
import '../../features/account/domain/repositories/account_repository.dart';
import '../../features/account/domain/usecases/delete_account.dart';
import '../../features/account/presentation/bloc/delete_account_bloc.dart';
import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/datasources/social_credential_data_source.dart';
import '../../features/auth/data/datasources/url_scheme_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/resend_sign_up_code.dart';
import '../../features/auth/domain/usecases/reset_password.dart';
import '../../features/auth/domain/usecases/send_password_reset_code.dart';
import '../../features/auth/domain/usecases/sign_in.dart';
import '../../features/auth/domain/usecases/sign_in_with_provider.dart';
import '../../features/auth/domain/usecases/sign_out.dart';
import '../../features/auth/domain/usecases/sign_up.dart';
import '../../features/auth/domain/usecases/verify_email.dart';
import '../../features/auth/domain/usecases/verify_password_reset_code.dart';
import '../../features/auth/domain/usecases/watch_auth_user.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/forgot_password_bloc.dart';
import '../../features/auth/presentation/bloc/sign_in_bloc.dart';
import '../../features/auth/presentation/bloc/sign_up_bloc.dart';
import '../../features/auth/presentation/bloc/verify_email_bloc.dart';
import '../../features/expenses/data/datasources/expense_remote_data_source.dart';
import '../../features/expenses/data/repositories/expense_repository_impl.dart';
import '../../features/expenses/domain/repositories/expense_repository.dart';
import '../../features/expenses/domain/usecases/add_expense.dart';
import '../../features/expenses/domain/usecases/delete_expense.dart';
import '../../features/expenses/domain/usecases/get_expense.dart';
import '../../features/expenses/domain/usecases/get_expense_month.dart';
import '../../features/expenses/domain/usecases/update_expense.dart';
import '../../features/expenses/presentation/bloc/expense_form_bloc.dart';
import '../../features/expenses/presentation/bloc/expenses_bloc.dart';
import '../../features/fuel/data/datasources/fuel_remote_data_source.dart';
import '../../features/fuel/data/repositories/fuel_repository_impl.dart';
import '../../features/fuel/domain/repositories/fuel_repository.dart';
import '../../features/fuel/domain/usecases/add_fuel_entry.dart';
import '../../features/fuel/domain/usecases/calculate_fuel_average.dart';
import '../../features/fuel/domain/usecases/delete_fuel_entry.dart';
import '../../features/fuel/domain/usecases/get_fuel_entry.dart';
import '../../features/fuel/domain/usecases/get_fuel_month_summary.dart';
import '../../features/fuel/domain/usecases/update_fuel_entry.dart';
import '../../features/fuel/presentation/bloc/fuel_form_bloc.dart';
import '../../features/fuel/presentation/bloc/fuel_log_bloc.dart';
import '../../features/help/data/datasources/faq_remote_data_source.dart';
import '../../features/help/data/datasources/support_remote_data_source.dart';
import '../../features/help/data/repositories/faq_repository_impl.dart';
import '../../features/help/data/repositories/support_repository_impl.dart';
import '../../features/help/domain/repositories/faq_repository.dart';
import '../../features/help/domain/repositories/support_repository.dart';
import '../../features/help/domain/usecases/get_faqs.dart';
import '../../features/help/domain/usecases/search_faqs.dart';
import '../../features/help/domain/usecases/submit_support_ticket.dart';
import '../../features/help/presentation/bloc/faqs_bloc.dart';
import '../../features/help/presentation/bloc/support_form_bloc.dart';
import '../../features/home/domain/usecases/get_home_dashboard.dart';
import '../../features/home/presentation/bloc/home_bloc.dart';
import '../../features/notifications/data/datasources/notification_remote_data_source.dart';
import '../../features/notifications/data/repositories/notification_repository_impl.dart';
import '../../features/notifications/domain/repositories/notification_repository.dart';
import '../../features/notifications/domain/usecases/get_notifications.dart';
import '../../features/notifications/domain/usecases/get_unread_notification_count.dart';
import '../../features/notifications/domain/usecases/mark_all_notifications_read.dart';
import '../../features/notifications/domain/usecases/mark_notification_read.dart';
import '../../features/notifications/presentation/bloc/notification_badge_bloc.dart';
import '../../features/notifications/presentation/bloc/notifications_bloc.dart';
import '../../features/oil_change/data/datasources/local_notification_data_source.dart';
import '../../features/oil_change/data/datasources/oil_change_remote_data_source.dart';
import '../../features/oil_change/data/datasources/oil_reminder_local_data_source.dart';
import '../../features/oil_change/data/repositories/oil_change_repository_impl.dart';
import '../../features/oil_change/data/repositories/oil_reminder_repository_impl.dart';
import '../../features/oil_change/domain/entities/oil_reminder_texts.dart';
import '../../features/oil_change/domain/repositories/oil_change_repository.dart';
import '../../features/oil_change/domain/repositories/oil_reminder_repository.dart';
import '../../features/oil_change/domain/usecases/delete_oil_change.dart';
import '../../features/oil_change/domain/usecases/get_oil_change_overview.dart';
import '../../features/oil_change/domain/usecases/log_oil_change.dart';
import '../../features/oil_change/domain/usecases/sync_oil_reminders.dart';
import '../../features/oil_change/domain/usecases/update_oil_reminder_settings.dart';
import '../../features/oil_change/presentation/bloc/oil_change_bloc.dart';
import '../../features/oil_change/presentation/bloc/oil_change_log_bloc.dart';
import '../../features/oil_change/presentation/bloc/oil_reminder_bloc.dart';
import '../../features/oil_change/presentation/widgets/localized_oil_reminder_texts.dart';
import '../../features/profile/data/datasources/profile_remote_data_source.dart';
import '../../features/profile/data/repositories/profile_repository_impl.dart';
import '../../features/profile/domain/repositories/profile_repository.dart';
import '../../features/profile/domain/usecases/get_profile.dart';
import '../../features/profile/domain/usecases/update_profile.dart';
import '../../features/profile/presentation/bloc/edit_profile_bloc.dart';
import '../../features/profile/presentation/bloc/profile_bloc.dart';
import '../../features/theme/data/datasources/theme_local_data_source.dart';
import '../../features/theme/data/repositories/theme_repository_impl.dart';
import '../../features/theme/domain/repositories/theme_repository.dart';
import '../../features/theme/domain/usecases/get_theme_mode.dart';
import '../../features/theme/domain/usecases/set_theme_mode.dart';
import '../../features/theme/presentation/bloc/theme_bloc.dart';
import '../../features/trips/data/datasources/android_recording_data_source.dart';
import '../../features/trips/data/datasources/ios_recording_data_source.dart';
import '../../features/trips/data/datasources/location_data_source.dart';
import '../../features/trips/data/datasources/place_name_data_source.dart';
import '../../features/trips/data/datasources/recording_service_data_source.dart';
import '../../features/trips/data/datasources/trip_buffer_data_source.dart';
import '../../features/trips/data/datasources/trip_recorder.dart';
import '../../features/trips/data/datasources/trip_remote_data_source.dart';
import '../../features/trips/data/repositories/place_name_repository_impl.dart';
import '../../features/trips/data/repositories/trip_recorder_repository_impl.dart';
import '../../features/trips/data/repositories/trip_repository_impl.dart';
import '../../features/trips/domain/entities/trip_notification_texts.dart';
import '../../features/trips/domain/repositories/place_name_repository.dart';
import '../../features/trips/domain/repositories/trip_recorder_repository.dart';
import '../../features/trips/domain/repositories/trip_repository.dart';
import '../../features/trips/domain/usecases/delete_trip.dart';
import '../../features/trips/domain/usecases/discard_trip.dart';
import '../../features/trips/domain/usecases/end_trip.dart';
import '../../features/trips/domain/usecases/get_location_access.dart';
import '../../features/trips/domain/usecases/get_trip.dart';
import '../../features/trips/domain/usecases/get_trip_history.dart';
import '../../features/trips/domain/usecases/open_location_settings.dart';
import '../../features/trips/domain/usecases/request_location_access.dart';
import '../../features/trips/domain/usecases/resume_trip.dart';
import '../../features/trips/domain/usecases/start_trip.dart';
import '../../features/trips/domain/usecases/stop_trip_recording.dart';
import '../../features/trips/domain/usecases/watch_active_trip.dart';
import '../../features/trips/presentation/bloc/trip_detail_bloc.dart';
import '../../features/trips/presentation/bloc/trip_history_bloc.dart';
import '../../features/trips/presentation/bloc/trip_recording_bloc.dart';
import '../../features/trips/presentation/bloc/trip_settings_bloc.dart';
import '../../features/trips/presentation/widgets/localized_trip_notification_texts.dart';
import '../../features/push/data/datasources/device_token_remote_data_source.dart';
import '../../features/push/data/datasources/push_messaging_data_source.dart';
import '../../features/push/data/datasources/push_prompt_local_data_source.dart';
import '../../features/push/data/repositories/push_repository_impl.dart';
import '../../features/push/domain/repositories/push_repository.dart';
import '../../features/push/domain/usecases/register_device.dart';
import '../../features/push/domain/usecases/request_push_permission.dart';
import '../../features/push/domain/usecases/save_device_id.dart';
import '../../features/push/domain/usecases/unregister_device.dart';
import '../../features/push/domain/usecases/watch_device_ids.dart';
import '../../features/push/domain/usecases/watch_foreground_pushes.dart';
import '../../features/push/domain/usecases/watch_opened_pushes.dart';
import '../../features/push/presentation/bloc/push_bloc.dart';
import '../../features/vehicles/data/datasources/vehicle_catalog_local_data_source.dart';
import '../../features/vehicles/data/datasources/vehicle_remote_data_source.dart';
import '../../features/vehicles/data/repositories/vehicle_catalog_repository_impl.dart';
import '../../features/vehicles/data/repositories/vehicle_repository_impl.dart';
import '../../features/vehicles/domain/repositories/vehicle_catalog_repository.dart';
import '../../features/vehicles/domain/repositories/vehicle_repository.dart';
import '../../features/vehicles/domain/usecases/add_vehicle.dart';
import '../../features/vehicles/domain/usecases/delete_vehicle.dart';
import '../../features/vehicles/domain/usecases/get_vehicle.dart';
import '../../features/vehicles/domain/usecases/get_vehicle_catalog.dart';
import '../../features/vehicles/domain/usecases/set_default_vehicle.dart';
import '../../features/vehicles/domain/usecases/update_vehicle.dart';
import '../../features/vehicles/domain/usecases/watch_default_vehicle.dart';
import '../../features/vehicles/domain/usecases/watch_vehicle_selection.dart';
import '../../features/vehicles/domain/usecases/watch_vehicles.dart';
import '../../features/vehicles/presentation/bloc/vehicle_catalog_bloc.dart';
import '../../features/vehicles/presentation/bloc/vehicle_form_bloc.dart';
import '../../features/vehicles/presentation/bloc/vehicles_bloc.dart';
import '../../app/router/app_router.dart';
import '../../app/trip_recording_task.dart';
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
  String googleWebClientId = '',
  String googleIosClientId = '',
  FirebaseOptions? firebaseOptions,
  Map<AppLink, Uri> links = const {},
}) async {
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
  );

  getIt
    ..registerLazySingleton<SupabaseClient>(() => Supabase.instance.client)
    ..registerLazySingleton<SharedPreferencesAsync>(SharedPreferencesAsync.new)
    ..registerLazySingleton<ImagePicker>(ImagePicker.new);

  final firebaseReady = await _initFirebase(firebaseOptions);

  _initMedia();
  _initTheme();
  _initAuth(GoogleClientIds(web: googleWebClientId, ios: googleIosClientId));
  _initProfile();
  _initVehicles();
  _initFuel();
  _initExpenses();
  _initOilChange();
  _initNotifications();
  _initHome();
  _initHelp();
  _initAccount();
  _initTrips();
  _initPush(firebaseReady);
  _initLinks(links);
}

/// Push is optional, so a bad Firebase setup must not stop the app.
Future<bool> _initFirebase(FirebaseOptions? options) async {
  if (options == null) return false;
  try {
    await Firebase.initializeApp(options: options);
    return true;
  } on Exception catch (e, stackTrace) {
    log('Firebase not started', error: e, stackTrace: stackTrace);
    return false;
  }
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

/// Auth: email/password, verify email, forgot password, Google and Apple.
void _initAuth(GoogleClientIds googleClientIds) {
  getIt
    // Data sources
    ..registerLazySingleton<UrlSchemeDataSource>(
      () => const UrlSchemeDataSourceImpl(
        MethodChannel(UrlSchemeDataSourceImpl.channelName),
      ),
    )
    ..registerLazySingleton<SocialCredentialDataSource>(
      () => SocialCredentialDataSourceImpl(
        google: GoogleSignIn.instance,
        requestAppleCredential: SignInWithApple.getAppleIDCredential,
        urlSchemes: getIt(),
        clientIds: googleClientIds,
        platform: defaultTargetPlatform,
        generateNonce: getIt<SupabaseClient>().auth.generateRawNonce,
      ),
    )
    ..registerLazySingleton<AuthRemoteDataSource>(
      () => AuthRemoteDataSourceImpl(getIt()),
    )
    // Repositories
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(getIt(), getIt()),
    )
    // Use cases
    ..registerLazySingleton(() => WatchAuthUser(getIt()))
    ..registerLazySingleton(() => SignIn(getIt()))
    ..registerLazySingleton(() => SignInWithProvider(getIt()))
    ..registerLazySingleton(() => SignUp(getIt()))
    ..registerLazySingleton(() => VerifyEmail(getIt()))
    ..registerLazySingleton(() => ResendSignUpCode(getIt()))
    ..registerLazySingleton(() => SendPasswordResetCode(getIt()))
    ..registerLazySingleton(() => VerifyPasswordResetCode(getIt()))
    ..registerLazySingleton(() => ResetPassword(getIt()))
    ..registerLazySingleton(() => SignOut(getIt(), getIt()))
    // Blocs. AuthBloc is app-wide: one instance, provided at the app root
    // and read by the router.
    ..registerLazySingleton(
      () => AuthBloc(watchAuthUser: getIt(), signOut: getIt()),
    )
    ..registerFactory(
      () => SignInBloc(signIn: getIt(), signInWithProvider: getIt()),
    )
    ..registerFactory(() => SignUpBloc(signUp: getIt()))
    ..registerFactory(
      () => VerifyEmailBloc(verifyEmail: getIt(), resendSignUpCode: getIt()),
    )
    ..registerFactory(
      () => ForgotPasswordBloc(
        sendPasswordResetCode: getIt(),
        verifyPasswordResetCode: getIt(),
        resetPassword: getIt(),
      ),
    );
}

/// Profile, edit profile, avatar.
void _initProfile() {
  getIt
    // Data sources
    ..registerLazySingleton<ProfileRemoteDataSource>(
      () => ProfileRemoteDataSourceImpl(getIt()),
    )
    // Repositories
    ..registerLazySingleton<ProfileRepository>(
      () => ProfileRepositoryImpl(getIt()),
    )
    // Use cases
    ..registerLazySingleton(() => GetProfile(getIt()))
    ..registerLazySingleton(() => UpdateProfile(getIt()))
    // Blocs
    ..registerFactory(() => ProfileBloc(getProfile: getIt()))
    ..registerFactory(
      () => EditProfileBloc(
        getProfile: getIt(),
        updateProfile: getIt(),
        pickImage: getIt(),
      ),
    );
}

/// Vehicles and the default vehicle.
void _initVehicles() {
  getIt
    // Data sources
    ..registerLazySingleton<VehicleRemoteDataSource>(
      () => VehicleRemoteDataSourceImpl(getIt()),
    )
    // Repositories
    ..registerLazySingleton<VehicleCatalogLocalDataSource>(
      () => const VehicleCatalogLocalDataSourceImpl(),
    )
    ..registerLazySingleton<VehicleCatalogRepository>(
      () => VehicleCatalogRepositoryImpl(getIt()),
    )
    ..registerLazySingleton(() => GetVehicleCatalog(getIt()))
    ..registerFactory(() => VehicleCatalogBloc(getVehicleCatalog: getIt()))
    ..registerLazySingleton<VehicleRepository>(
      () => VehicleRepositoryImpl(getIt()),
    )
    // Use cases. WatchDefaultVehicle is for Home and trips;
    // WatchVehicleSelection for fuel, expenses and oil change, which let the
    // user pick a vehicle.
    ..registerLazySingleton(() => WatchVehicles(getIt()))
    ..registerLazySingleton(() => WatchDefaultVehicle(getIt()))
    ..registerLazySingleton(() => WatchVehicleSelection(getIt()))
    ..registerLazySingleton(() => GetVehicle(getIt()))
    ..registerLazySingleton(() => AddVehicle(getIt()))
    ..registerLazySingleton(() => UpdateVehicle(getIt()))
    ..registerLazySingleton(() => DeleteVehicle(getIt()))
    ..registerLazySingleton(() => SetDefaultVehicle(getIt()))
    // Blocs
    ..registerFactory(
      () => VehiclesBloc(
        watchVehicles: getIt(),
        deleteVehicle: getIt(),
        setDefaultVehicle: getIt(),
      ),
    )
    ..registerFactory(
      () => VehicleFormBloc(
        getVehicle: getIt(),
        addVehicle: getIt(),
        updateVehicle: getIt(),
        deleteVehicle: getIt(),
      ),
    );
}

/// Fuel log and fuel average.
void _initFuel() {
  getIt
    // Data sources
    ..registerLazySingleton<FuelRemoteDataSource>(
      () => FuelRemoteDataSourceImpl(getIt()),
    )
    // Repositories
    ..registerLazySingleton<FuelRepository>(() => FuelRepositoryImpl(getIt()))
    // Use cases
    ..registerLazySingleton(CalculateFuelAverage.new)
    ..registerLazySingleton(() => GetFuelMonthSummary(getIt(), getIt()))
    ..registerLazySingleton(() => GetFuelEntry(getIt()))
    ..registerLazySingleton(() => AddFuelEntry(getIt(), getIt()))
    ..registerLazySingleton(() => UpdateFuelEntry(getIt()))
    ..registerLazySingleton(() => DeleteFuelEntry(getIt()))
    // Blocs
    ..registerFactory(
      () => FuelLogBloc(
        watchVehicleSelection: getIt(),
        getFuelMonthSummary: getIt(),
      ),
    )
    ..registerFactory(
      () => FuelFormBloc(
        watchVehicleSelection: getIt(),
        getVehicle: getIt(),
        getFuelEntry: getIt(),
        addFuelEntry: getIt(),
        updateFuelEntry: getIt(),
        deleteFuelEntry: getIt(),
      ),
    );
}

/// Expenses and receipts.
void _initExpenses() {
  getIt
    // Data sources
    ..registerLazySingleton<ExpenseRemoteDataSource>(
      () => ExpenseRemoteDataSourceImpl(getIt()),
    )
    // Repositories
    ..registerLazySingleton<ExpenseRepository>(
      () => ExpenseRepositoryImpl(getIt()),
    )
    // Use cases
    ..registerLazySingleton(() => GetExpenseMonth(getIt()))
    ..registerLazySingleton(() => GetExpense(getIt()))
    ..registerLazySingleton(() => AddExpense(getIt(), getIt()))
    ..registerLazySingleton(() => UpdateExpense(getIt(), getIt()))
    ..registerLazySingleton(() => DeleteExpense(getIt()))
    // Blocs
    ..registerFactory(
      () => ExpensesBloc(
        watchVehicleSelection: getIt(),
        getExpenseMonth: getIt(),
      ),
    )
    ..registerFactory(
      () => ExpenseFormBloc(
        watchVehicleSelection: getIt(),
        getVehicle: getIt(),
        getExpense: getIt(),
        addExpense: getIt(),
        updateExpense: getIt(),
        deleteExpense: getIt(),
        pickImage: getIt(),
      ),
    );
}

/// Oil change and its reminders.
void _initOilChange() {
  getIt
    // Data sources
    ..registerLazySingleton<OilChangeRemoteDataSource>(
      () => OilChangeRemoteDataSourceImpl(getIt()),
    )
    ..registerLazySingleton<OilReminderLocalDataSource>(
      () => OilReminderLocalDataSourceImpl(getIt()),
    )
    ..registerLazySingleton(FlutterLocalNotificationsPlugin.new)
    ..registerLazySingleton<LocalNotificationDataSource>(
      () => LocalNotificationDataSourceImpl(getIt()),
    )
    // Repositories
    ..registerLazySingleton<OilChangeRepository>(
      () => OilChangeRepositoryImpl(getIt()),
    )
    ..registerLazySingleton<OilReminderRepository>(
      () => OilReminderRepositoryImpl(getIt(), getIt()),
    )
    ..registerLazySingleton<OilReminderTexts>(
      () => LocalizedOilReminderTexts(() => PlatformDispatcher.instance.locale),
    )
    // Use cases
    ..registerLazySingleton(() => GetOilChangeOverview(getIt()))
    ..registerLazySingleton(() => LogOilChange(getIt(), getIt(), getIt()))
    ..registerLazySingleton(() => DeleteOilChange(getIt()))
    ..registerLazySingleton(() => UpdateOilReminderSettings(getIt(), getIt()))
    ..registerLazySingleton(
      () => SyncOilReminders(
        getIt(),
        getIt(),
        getIt(),
        pushSendsDistance: getIt<PushRepository>().isSupported,
      ),
    )
    // Blocs. OilReminderBloc is app-wide, provided at the app root.
    ..registerFactory(
      () => OilChangeBloc(
        watchVehicleSelection: getIt(),
        getOverview: getIt(),
        deleteOilChange: getIt(),
        updateSettings: getIt(),
        syncReminders: getIt(),
      ),
    )
    ..registerFactory(
      () => OilChangeLogBloc(
        watchVehicleSelection: getIt(),
        getVehicle: getIt(),
        logOilChange: getIt(),
        syncReminders: getIt(),
      ),
    )
    ..registerLazySingleton(
      () => OilReminderBloc(watchVehicles: getIt(), syncReminders: getIt()),
    );
}

/// Notifications inbox.
void _initNotifications() {
  getIt
    // Data sources
    ..registerLazySingleton<NotificationRemoteDataSource>(
      () => NotificationRemoteDataSourceImpl(getIt()),
    )
    // Repositories
    ..registerLazySingleton<NotificationRepository>(
      () => NotificationRepositoryImpl(getIt()),
    )
    // Use cases
    ..registerLazySingleton(() => GetNotifications(getIt()))
    ..registerLazySingleton(() => GetUnreadNotificationCount(getIt()))
    ..registerLazySingleton(() => MarkNotificationRead(getIt()))
    ..registerLazySingleton(() => MarkAllNotificationsRead(getIt()))
    // Blocs
    ..registerFactory(
      () => NotificationsBloc(
        getNotifications: getIt(),
        markNotificationRead: getIt(),
        markAllNotificationsRead: getIt(),
      ),
    )
    ..registerFactory(
      () => NotificationBadgeBloc(getUnreadNotificationCount: getIt()),
    );
}

/// Home dashboard.
void _initHome() {
  getIt
    // Use cases
    ..registerLazySingleton(
      () => GetHomeDashboard(getIt(), getIt(), getIt(), getIt(), getIt()),
    )
    // Blocs
    ..registerFactory(
      () => HomeBloc(
        watchDefaultVehicle: getIt(),
        getHomeDashboard: getIt(),
        getProfile: getIt(),
      ),
    );
}

/// FAQs and contact support.
void _initHelp() {
  getIt
    // Data sources
    ..registerLazySingleton<FaqRemoteDataSource>(
      () => FaqRemoteDataSourceImpl(getIt()),
    )
    ..registerLazySingleton<SupportRemoteDataSource>(
      () => SupportRemoteDataSourceImpl(getIt()),
    )
    // Repositories
    ..registerLazySingleton<FaqRepository>(() => FaqRepositoryImpl(getIt()))
    ..registerLazySingleton<SupportRepository>(
      () => SupportRepositoryImpl(getIt()),
    )
    // Use cases
    ..registerLazySingleton(() => GetFaqs(getIt()))
    ..registerLazySingleton(SearchFaqs.new)
    ..registerLazySingleton(() => SubmitSupportTicket(getIt()))
    // Blocs
    ..registerFactory(() => FaqsBloc(getFaqs: getIt(), searchFaqs: getIt()))
    ..registerFactory(
      () => SupportFormBloc(pickImage: getIt(), submitSupportTicket: getIt()),
    );
}

/// Delete account.
void _initAccount() {
  getIt
    // Data sources
    ..registerLazySingleton<AccountRemoteDataSource>(
      () => AccountRemoteDataSourceImpl(getIt()),
    )
    // Repositories
    ..registerLazySingleton<AccountRepository>(
      () => AccountRepositoryImpl(getIt()),
    )
    // Use cases
    ..registerLazySingleton(() => DeleteAccount(getIt()))
    // Blocs
    ..registerFactory(() => DeleteAccountBloc(deleteAccount: getIt()));
}

/// Trip recording, history and settings.
void _initTrips() {
  getIt
    // Data sources
    ..registerLazySingleton<TripRemoteDataSource>(
      () => TripRemoteDataSourceImpl(getIt()),
    )
    ..registerLazySingleton<TripBufferDataSource>(
      () => TripBufferDataSourceImpl(getApplicationSupportDirectory),
    )
    ..registerLazySingleton<LocationDataSource>(
      () => LocationDataSourceImpl(GeolocatorPlatform.instance),
    )
    ..registerLazySingleton<PlaceNameDataSource>(
      () => PlaceNameDataSourceImpl(Geocoding().placemarkFromCoordinates),
    )
    ..registerLazySingleton<TripNotificationTexts>(
      () => LocalizedTripNotificationTexts(
        () => PlatformDispatcher.instance.locale,
      ),
    )
    ..registerLazySingleton<RecordingServiceDataSource>(
      () => defaultTargetPlatform == TargetPlatform.iOS
          ? IosRecordingDataSource(
              TripRecorder(getIt(), getIt()),
              getIt(),
              getIt(),
            )
          : AndroidRecordingDataSource(
              getIt(),
              taskCallback: tripRecordingCallback,
              openRoute: AppRoutes.liveTrip,
            ),
    )
    // Repositories
    ..registerLazySingleton<TripRepository>(() => TripRepositoryImpl(getIt()))
    ..registerLazySingleton<PlaceNameRepository>(
      () => PlaceNameRepositoryImpl(getIt()),
    )
    ..registerLazySingleton<TripRecorderRepository>(
      () => TripRecorderRepositoryImpl(
        getIt(),
        getIt(),
        getIt(),
        currentUserId: () => getIt<SupabaseClient>().auth.currentUser?.id,
      ),
    )
    // Use cases
    ..registerLazySingleton(() => StartTrip(getIt(), getIt()))
    ..registerLazySingleton(() => EndTrip(getIt(), getIt(), getIt()))
    ..registerLazySingleton(() => ResumeTrip(getIt()))
    ..registerLazySingleton(() => DiscardTrip(getIt()))
    ..registerLazySingleton(() => StopTripRecording(getIt()))
    ..registerLazySingleton(() => WatchActiveTrip(getIt()))
    ..registerLazySingleton(() => GetLocationAccess(getIt()))
    ..registerLazySingleton(() => RequestLocationAccess(getIt()))
    ..registerLazySingleton(() => OpenLocationSettings(getIt()))
    ..registerLazySingleton(() => GetTripHistory(getIt()))
    ..registerLazySingleton(() => GetTrip(getIt()))
    ..registerLazySingleton(() => DeleteTrip(getIt()))
    // Blocs. TripRecordingBloc is app-wide, provided at the app root.
    ..registerLazySingleton(
      () => TripRecordingBloc(
        watchActiveTrip: getIt(),
        startTrip: getIt(),
        endTrip: getIt(),
        resumeTrip: getIt(),
        discardTrip: getIt(),
        stopTripRecording: getIt(),
        getLocationAccess: getIt(),
        requestLocationAccess: getIt(),
        openLocationSettings: getIt(),
      ),
    )
    ..registerFactory(
      () => TripHistoryBloc(
        watchDefaultVehicle: getIt(),
        getTripHistory: getIt(),
      ),
    )
    ..registerFactory(
      () => TripDetailBloc(
        getTrip: getIt(),
        getVehicle: getIt(),
        deleteTrip: getIt(),
      ),
    )
    ..registerFactory(
      () => TripSettingsBloc(
        watchVehicles: getIt(),
        setDefaultVehicle: getIt(),
        getLocationAccess: getIt(),
        requestLocationAccess: getIt(),
        openLocationSettings: getIt(),
      ),
    );
}

/// Push notifications (Android).
void _initPush(bool firebaseReady) {
  getIt
    // Data sources
    ..registerLazySingleton<PushMessagingDataSource>(
      () => firebaseReady
          ? FirebasePushMessagingDataSource(
              FirebaseMessaging.instance,
              onMessage: FirebaseMessaging.onMessage,
              onMessageOpened: FirebaseMessaging.onMessageOpenedApp,
            )
          : const DisabledPushMessagingDataSource(),
    )
    ..registerLazySingleton<DeviceTokenRemoteDataSource>(
      () => DeviceTokenRemoteDataSourceImpl(getIt()),
    )
    ..registerLazySingleton<PushPromptLocalDataSource>(
      () => PushPromptLocalDataSourceImpl(getIt()),
    )
    // Repositories
    ..registerLazySingleton<PushRepository>(
      () => PushRepositoryImpl(
        getIt(),
        getIt(),
        getIt(),
        platform: defaultTargetPlatform.name.toLowerCase(),
      ),
    )
    // Use cases
    ..registerLazySingleton(() => RequestPushPermission(getIt()))
    ..registerLazySingleton(() => RegisterDevice(getIt()))
    ..registerLazySingleton(() => UnregisterDevice(getIt()))
    ..registerLazySingleton(() => WatchDeviceIds(getIt()))
    ..registerLazySingleton(() => SaveDeviceId(getIt()))
    ..registerLazySingleton(() => WatchOpenedPushes(getIt()))
    ..registerLazySingleton(() => WatchForegroundPushes(getIt()))
    // Blocs. PushBloc is app-wide, provided at the app root.
    ..registerLazySingleton(
      () => PushBloc(
        registerDevice: getIt(),
        requestPermission: getIt(),
        unregisterDevice: getIt(),
        watchDeviceIds: getIt(),
        saveDeviceId: getIt(),
        watchOpenedPushes: getIt(),
        watchForegroundPushes: getIt(),
        markNotificationRead: getIt(),
      ),
    );
}

void _initLinks(Map<AppLink, Uri> links) {
  getIt
    ..registerLazySingleton<LinkLauncherDataSource>(
      () => LinkLauncherDataSourceImpl(
        // Web pages open in an in-app browser (SFSafariViewController /
        // Custom Tabs) so the user stays in the app; mailto: goes to Mail.
        (uri) async {
          if (uri.scheme != 'https' && uri.scheme != 'http') {
            return launchUrl(uri, mode: LaunchMode.externalApplication);
          }
          // For the in-app browser `false` only means the user closed it
          // before the page finished loading; real failures throw.
          await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
          return true;
        },
      ),
    )
    ..registerLazySingleton<LinkRepository>(
      () => LinkRepositoryImpl(getIt(), links: links),
    )
    ..registerLazySingleton(() => OpenLink(getIt()))
    ..registerFactory(() => LinkBloc(openLink: getIt()));
}
