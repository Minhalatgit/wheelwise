import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/di/injection.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import 'app.dart';
import 'app_bloc_observer.dart';
import 'config/env.dart';
import 'config/flavor.dart';
import 'router/app_router.dart';

/// Shared startup for every flavor's `main`.
Future<void> bootstrap(Flavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Env.load(flavor);

  if (flavor == Flavor.dev) {
    Bloc.observer = const AppBlocObserver();
  }

  await configureDependencies(
    supabaseUrl: Env.supabaseUrl,
    supabasePublishableKey: Env.supabasePublishableKey,
    googleWebClientId: Env.googleWebClientId,
    googleIosClientId: Env.googleIosClientId,
  );

  final authBloc = getIt<AuthBloc>()..add(const AuthSubscriptionRequested());
  runApp(
    App(
      flavor: flavor,
      router: AppRouter.create(authBloc: authBloc),
      authBloc: authBloc,
    ),
  );
}
