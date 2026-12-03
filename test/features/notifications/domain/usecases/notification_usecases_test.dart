import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/notifications/domain/entities/app_notification.dart';
import 'package:wheelwise/features/notifications/domain/usecases/get_notifications.dart';
import 'package:wheelwise/features/notifications/domain/usecases/get_unread_notification_count.dart';
import 'package:wheelwise/features/notifications/domain/usecases/mark_all_notifications_read.dart';
import 'package:wheelwise/features/notifications/domain/usecases/mark_notification_read.dart';

import '../../../../helpers/mocks/notifications_mocks.dart';

void main() {
  late MockNotificationRepository repository;

  setUp(() => repository = MockNotificationRepository());

  const failure = Err<Never>(NetworkFailure());

  test('GetNotifications returns the repository result', () async {
    const result = Success<List<AppNotification>>([]);
    when(repository.getNotifications).thenAnswer((_) async => result);

    expect(await GetNotifications(repository)(const NoParams()), result);
  });

  test('GetUnreadNotificationCount returns the repository result', () async {
    when(repository.getUnreadCount).thenAnswer((_) async => failure);

    expect(
      await GetUnreadNotificationCount(repository)(const NoParams()),
      failure,
    );
  });

  test('MarkNotificationRead marks that id', () async {
    when(() => repository.markRead('n1')).thenAnswer((_) async => failure);

    expect(
      await MarkNotificationRead(repository)(
        const MarkNotificationReadParams('n1'),
      ),
      failure,
    );
  });

  test('MarkAllNotificationsRead marks everything', () async {
    when(repository.markAllRead).thenAnswer((_) async => failure);

    expect(
      await MarkAllNotificationsRead(repository)(const NoParams()),
      failure,
    );
  });
}
