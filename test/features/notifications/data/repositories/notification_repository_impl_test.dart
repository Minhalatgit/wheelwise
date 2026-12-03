import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/notifications/data/models/notification_model.dart';
import 'package:wheelwise/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:wheelwise/features/notifications/domain/entities/app_notification.dart';

import '../../../../helpers/mocks/notifications_mocks.dart';

void main() {
  late MockNotificationRemoteDataSource remote;
  late NotificationRepositoryImpl repository;

  setUp(() {
    remote = MockNotificationRemoteDataSource();
    repository = NotificationRepositoryImpl(remote);
  });

  final model = NotificationModel(
    id: 'n1',
    type: 'welcome',
    payload: const {},
    createdAt: DateTime.utc(2026, 12, 3),
  );

  test('maps models to entities', () async {
    when(remote.getNotifications).thenAnswer((_) async => [model]);

    final result = await repository.getNotifications();

    expect((result as Success<List<AppNotification>>).data, [model.toEntity()]);
  });

  test('passes the count and the writes through', () async {
    when(remote.getUnreadCount).thenAnswer((_) async => 3);
    when(() => remote.markRead('n1')).thenAnswer((_) async {});
    when(remote.markAllRead).thenAnswer((_) async {});

    expect((await repository.getUnreadCount() as Success<int>).data, 3);
    expect(await repository.markRead('n1'), isA<Success<void>>());
    expect(await repository.markAllRead(), isA<Success<void>>());
  });

  for (final (exception, failure) in <(AppException, Type)>[
    (const ServerException(), ServerFailure),
    (const NetworkException(), NetworkFailure),
    (const AuthenticationException(), AuthenticationFailure),
    (const PermissionException(), PermissionFailure),
    (const RateLimitException(), RateLimitFailure),
  ]) {
    test('maps ${exception.runtimeType} to $failure', () async {
      when(remote.getNotifications).thenThrow(exception);
      when(remote.getUnreadCount).thenThrow(exception);
      when(() => remote.markRead('n1')).thenThrow(exception);
      when(remote.markAllRead).thenThrow(exception);

      for (final result in <Result<Object?>>[
        await repository.getNotifications(),
        await repository.getUnreadCount(),
        await repository.markRead('n1'),
        await repository.markAllRead(),
      ]) {
        expect((result as Err).failure.runtimeType, failure);
      }
    });
  }
}
