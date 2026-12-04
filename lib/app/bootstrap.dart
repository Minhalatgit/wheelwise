import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart'
    show MapboxOptions;
import 'package:material_ui/material_ui.dart';

import '../core/di/injection.dart';
import '../core/links/domain/entities/app_link.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import 'app.dart';
import 'app_bloc_observer.dart';
import 'config/env.dart';
import 'config/flavor.dart';
import 'router/app_router.dart';
import 'trip_recording_task.dart';

/// Shared startup for every flavor's `main`.
Future<void> bootstrap(Flavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Env.load(flavor);
  final mapboxToken = Env.mapboxAccessToken;
  if (mapboxToken != null) MapboxOptions.setAccessToken(mapboxToken);
  // Lets the trip recording service talk to the app.
  FlutterForegroundTask.initCommunicationPort();

  if (flavor == Flavor.dev) {
    Bloc.observer = const AppBlocObserver();
  }

  final firebase = defaultTargetPlatform == TargetPlatform.android
      ? Env.firebaseAndroid
      : null;

  await configureDependencies(
    firebaseOptions: firebase == null
        ? null
        : FirebaseOptions(
            projectId: firebase.projectId,
            messagingSenderId: firebase.senderId,
            apiKey: firebase.apiKey,
            appId: firebase.appId,
          ),
    supabaseUrl: Env.supabaseUrl,
    supabasePublishableKey: Env.supabasePublishableKey,
    googleWebClientId: Env.googleWebClientId,
    googleIosClientId: Env.googleIosClientId,
    links: {
      AppLink.terms: ?Env.termsUrl,
      AppLink.privacyPolicy: ?Env.privacyUrl,
      AppLink.supportEmail: ?Env.supportEmail,
    },
  );

  final authBloc = getIt<AuthBloc>()..add(const AuthSubscriptionRequested());
  final router = AppRouter.create(authBloc: authBloc);
  // Tapping the recording notification opens the live trip.
  FlutterForegroundTask.addTaskDataCallback((message) {
    final onLiveTrip =
        router.routerDelegate.currentConfiguration.last.matchedLocation ==
        AppRoutes.liveTrip;
    if (message == openLiveTripMessage && !onLiveTrip) {
      router.push(AppRoutes.liveTrip);
    }
  });
  runApp(App(flavor: flavor, router: router, authBloc: authBloc));
}
