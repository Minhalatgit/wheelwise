import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/notifications/presentation/bloc/notification_badge_bloc.dart';

import '../../../../helpers/mocks/notifications_mocks.dart';

void main() {
  late MockGetUnreadNotificationCount count;

  setUpAll(() => registerFallbackValue(const NoParams()));
  setUp(() => count = MockGetUnreadNotificationCount());

  NotificationBadgeBloc build() =>
      NotificationBadgeBloc(getUnreadNotificationCount: count);

  blocTest<NotificationBadgeBloc, NotificationBadgeState>(
    'emits the unread count',
    setUp: () =>
        when(() => count(any())).thenAnswer((_) async => const Success(2)),
    build: build,
    act: (bloc) => bloc.add(const NotificationBadgeRequested()),
    expect: () => [const NotificationBadgeLoadSuccess(2)],
  );

  blocTest<NotificationBadgeBloc, NotificationBadgeState>(
    'keeps the last count on failure',
    setUp: () =>
        when(() => count(any()))
            .thenAnswer((_) async => const Err(NetworkFailure())),
    build: build,
    seed: () => const NotificationBadgeLoadSuccess(2),
    act: (bloc) => bloc.add(const NotificationBadgeRequested()),
    expect: () => <NotificationBadgeState>[],
  );
}
