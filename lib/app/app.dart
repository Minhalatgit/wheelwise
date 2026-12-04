import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/di/injection.dart';
import '../core/links/presentation/bloc/link_bloc.dart';
import '../core/links/presentation/widgets/link_feedback.dart';
import '../core/widgets/dismiss_keyboard.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/oil_change/presentation/bloc/oil_reminder_bloc.dart';
import '../features/oil_change/presentation/widgets/oil_reminder_sync.dart';
import '../features/push/presentation/bloc/push_bloc.dart';
import '../features/push/presentation/widgets/push_sync.dart';
import '../features/theme/presentation/bloc/theme_bloc.dart';
import '../features/trips/presentation/bloc/trip_recording_bloc.dart';
import '../features/trips/presentation/widgets/trip_recording_sync.dart';
import '../l10n/gen/app_localizations.dart';
import 'config/flavor.dart';
import 'router/push_destination.dart';
import 'theme/app_theme.dart';

/// Root widget. Provides app-wide Blocs.
class App extends StatelessWidget {
  App({
    super.key,
    required this.flavor,
    required this.router,
    required this.authBloc,
  });

  final Flavor flavor;
  final GoRouter router;

  /// Shared with [router], which redirects on its state, so it is created
  /// (and subscribed) in `bootstrap` rather than here.
  final AuthBloc authBloc;

  /// Lets a push show a snackbar from above the `MaterialApp`.
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: authBloc),
        BlocProvider<ThemeBloc>(
          create: (_) => getIt<ThemeBloc>()..add(const ThemeStarted()),
        ),
        BlocProvider<OilReminderBloc>(create: (_) => getIt<OilReminderBloc>()),
        BlocProvider<TripRecordingBloc>(
          create: (_) => getIt<TripRecordingBloc>(),
        ),
        BlocProvider<PushBloc>(create: (_) => getIt<PushBloc>()),
        BlocProvider<LinkBloc>(create: (_) => getIt<LinkBloc>()),
      ],
      child: OilReminderSync(
        child: TripRecordingSync(
          child: PushSync(
            messengerKey: _messengerKey,
            onOpen: (type) => openPushDestination(router, type),
            child: LinkFeedback(
              messengerKey: _messengerKey,
              child: AppView(
                flavor: flavor,
                router: router,
                messengerKey: _messengerKey,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The `MaterialApp`, separate from [App] so it can be tested with a
/// mocked [ThemeBloc].
class AppView extends StatelessWidget {
  const AppView({
    super.key,
    required this.flavor,
    required this.router,
    this.messengerKey,
  });

  final Flavor flavor;
  final GoRouter router;
  final GlobalKey<ScaffoldMessengerState>? messengerKey;

  @override
  Widget build(BuildContext context) {
    final mode = context.select((ThemeBloc bloc) => bloc.state.mode);

    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: flavor == Flavor.dev,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode.toThemeMode(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      builder: (context, child) => DismissKeyboard(child: child!),
      scaffoldMessengerKey: messengerKey,
    );
  }
}
