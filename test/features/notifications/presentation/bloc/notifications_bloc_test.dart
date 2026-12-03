import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/notifications/domain/entities/app_notification.dart';
import 'package:wheelwise/features/notifications/domain/entities/notification_type.dart';
import 'package:wheelwise/features/notifications/domain/usecases/mark_notification_read.dart';
import 'package:wheelwise/features/notifications/presentation/bloc/notifications_bloc.dart';

import '../../../../helpers/mocks/notifications_mocks.dart';

void main() {
  late MockGetNotifications get;
  late MockMarkNotificationRead markRead;
  late MockMarkAllNotificationsRead markAll;

  final now = DateTime(2026, 12, 3, 12);
  final unread = AppNotification(
    id: 'n1',
    type: NotificationType.welcome,
    createdAt: now,
  );
  final other = AppNotification(
    id: 'n2',
    type: NotificationType.welcome,
    createdAt: now,
  );
  const failure = NetworkFailure();

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const MarkNotificationReadParams(''));
  });

  setUp(() {
    get = MockGetNotifications();
    markRead = MockMarkNotificationRead();
    markAll = MockMarkAllNotificationsRead();
  });

  NotificationsBloc build() => NotificationsBloc(
    getNotifications: get,
    markNotificationRead: markRead,
    markAllNotificationsRead: markAll,
    clock: () => now,
  );

  void loads(Result<List<AppNotification>> result) =>
      when(() => get(any())).thenAnswer((_) async => result);

  blocTest<NotificationsBloc, NotificationsState>(
    'loads the list',
    setUp: () => loads(Success([unread])),
    build: build,
    act: (bloc) => bloc.add(const NotificationsRequested()),
    expect: () => [
      const NotificationsLoadInProgress(),
      NotificationsLoadSuccess([unread]),
    ],
  );

  blocTest<NotificationsBloc, NotificationsState>(
    'shows a load failure',
    setUp: () => loads(const Err(failure)),
    build: build,
    act: (bloc) => bloc.add(const NotificationsRequested()),
    expect: () => [
      const NotificationsLoadInProgress(),
      const NotificationsLoadFailure(failure),
    ],
  );

  blocTest<NotificationsBloc, NotificationsState>(
    'refreshes without a loading state',
    setUp: () => loads(Success([unread, other])),
    build: build,
    seed: () => NotificationsLoadSuccess([unread]),
    act: (bloc) => bloc.add(const NotificationsRefreshed()),
    expect: () => [
      NotificationsLoadSuccess([unread, other]),
    ],
  );

  blocTest<NotificationsBloc, NotificationsState>(
    'keeps the list when a refresh fails',
    setUp: () => loads(const Err(failure)),
    build: build,
    seed: () => NotificationsLoadSuccess([unread]),
    act: (bloc) => bloc.add(const NotificationsRefreshed()),
    expect: () => [
      NotificationsActionFailure([unread], failure),
    ],
  );

  blocTest<NotificationsBloc, NotificationsState>(
    'marks the opened notification as read',
    setUp: () =>
        when(() => markRead(any()))
            .thenAnswer((_) async => const Success(null)),
    build: build,
    seed: () => NotificationsLoadSuccess([unread, other]),
    act: (bloc) => bloc.add(const NotificationOpened('n1')),
    expect: () => [
      NotificationsLoadSuccess([unread.markedRead(now), other]),
    ],
    verify: (_) =>
        verify(() => markRead(const MarkNotificationReadParams('n1')))
            .called(1),
  );

  blocTest<NotificationsBloc, NotificationsState>(
    'does nothing for a read notification',
    build: build,
    seed: () => NotificationsLoadSuccess([unread.markedRead(now)]),
    act: (bloc) => bloc
      ..add(const NotificationOpened('n1'))
      ..add(const NotificationsAllMarkedRead()),
    expect: () => <NotificationsState>[],
    verify: (_) {
      verifyNever(() => markRead(any()));
      verifyNever(() => markAll(any()));
    },
  );

  blocTest<NotificationsBloc, NotificationsState>(
    'keeps it unread when marking fails',
    setUp: () =>
        when(() => markRead(any())).thenAnswer((_) async => const Err(failure)),
    build: build,
    seed: () => NotificationsLoadSuccess([unread]),
    act: (bloc) => bloc.add(const NotificationOpened('n1')),
    expect: () => [
      NotificationsActionFailure([unread], failure),
    ],
  );

  blocTest<NotificationsBloc, NotificationsState>(
    'marks all as read',
    setUp: () =>
        when(() => markAll(any())).thenAnswer((_) async => const Success(null)),
    build: build,
    seed: () => NotificationsLoadSuccess([unread, other]),
    act: (bloc) => bloc.add(const NotificationsAllMarkedRead()),
    expect: () => [
      NotificationsLoadSuccess([unread.markedRead(now), other.markedRead(now)]),
    ],
  );

  blocTest<NotificationsBloc, NotificationsState>(
    'reports a failed mark all',
    setUp: () =>
        when(() => markAll(any())).thenAnswer((_) async => const Err(failure)),
    build: build,
    seed: () => NotificationsLoadSuccess([unread]),
    act: (bloc) => bloc.add(const NotificationsAllMarkedRead()),
    expect: () => [
      NotificationsActionFailure([unread], failure),
    ],
  );
}
