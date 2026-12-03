import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/features/auth/domain/entities/auth_user.dart';
import 'package:wheelwise/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_recording_bloc.dart';
import 'package:wheelwise/features/trips/presentation/widgets/localized_trip_notification_texts.dart';
import 'package:wheelwise/features/trips/presentation/widgets/trip_map.dart';
import 'package:wheelwise/features/trips/presentation/widgets/trip_recording_sync.dart';

import '../../../../helpers/mocks/auth_mocks.dart';
import '../../../../helpers/mocks/trips_mocks.dart';
import '../../../../helpers/pump_app.dart';
import '../../trip_test_data.dart';

void main() {
  test('notification texts, with English as fallback', () {
    final texts = LocalizedTripNotificationTexts(() => const Locale('xx'));

    expect(texts.title, 'Wheelwise · Recording trip');
    expect(
      texts.progress(
        distanceM: 12400,
        duration: const Duration(minutes: 24),
        vehicleName: 'Honda City',
      ),
      '12.4 km · 24 min · Honda City',
    );
  });

  testWidgets('without a key no map view is created', (tester) async {
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      debugDefaultTargetPlatformOverride = platform;
      await tester.pumpApp(
        TripMap(
          route: sampleTrip.route,
          isAvailable: false,
          unavailableMessage: 'No map',
          emptyMessage: 'Waiting',
        ),
      );

      expect(find.text('No map'), findsOneWidget);
      expect(find.byType(GoogleMap), findsNothing);
    }
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('with a key but no points it waits', (tester) async {
    await tester.pumpApp(
      const TripMap(
        route: [],
        isAvailable: true,
        unavailableMessage: 'No map',
        emptyMessage: 'Waiting',
      ),
    );

    expect(find.text('Waiting'), findsOneWidget);
    expect(find.byType(GoogleMap), findsNothing);
  });

  testWidgets('recording follows the signed-in user', (tester) async {
    final auth = MockAuthBloc();
    final recording = MockTripRecordingBloc();
    final states = StreamController<AuthState>();
    addTearDown(states.close);
    whenListen(auth, states.stream, initialState: const AuthInitial());
    when(() => recording.state).thenReturn(const TripRecordingInitial());

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: auth),
          BlocProvider<TripRecordingBloc>.value(value: recording),
        ],
        child: const TripRecordingSync(child: SizedBox()),
      ),
    );
    verifyNever(() => recording.add(const TripRecordingStarted()));

    states.add(const AuthAuthenticated(AuthUser(id: 'u1', email: 'a@b.c')));
    await tester.pump();
    verify(() => recording.add(const TripRecordingStarted())).called(1);

    states.add(const AuthUnauthenticated());
    await tester.pump();
    verify(() => recording.add(const TripRecordingStopped())).called(1);
  });
}
