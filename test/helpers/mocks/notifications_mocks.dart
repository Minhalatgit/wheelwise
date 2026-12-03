import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/features/notifications/data/datasources/notification_remote_data_source.dart';
import 'package:wheelwise/features/notifications/domain/repositories/notification_repository.dart';
import 'package:wheelwise/features/notifications/domain/usecases/get_notifications.dart';
import 'package:wheelwise/features/notifications/domain/usecases/get_unread_notification_count.dart';
import 'package:wheelwise/features/notifications/domain/usecases/mark_all_notifications_read.dart';
import 'package:wheelwise/features/notifications/domain/usecases/mark_notification_read.dart';
import 'package:wheelwise/features/notifications/presentation/bloc/notification_badge_bloc.dart';
import 'package:wheelwise/features/notifications/presentation/bloc/notifications_bloc.dart';

class MockNotificationRemoteDataSource extends Mock
    implements NotificationRemoteDataSource {}

class MockNotificationRepository extends Mock
    implements NotificationRepository {}

class MockGetNotifications extends Mock implements GetNotifications {}

class MockGetUnreadNotificationCount extends Mock
    implements GetUnreadNotificationCount {}

class MockMarkNotificationRead extends Mock implements MarkNotificationRead {}

class MockMarkAllNotificationsRead extends Mock
    implements MarkAllNotificationsRead {}

class MockNotificationsBloc
    extends MockBloc<NotificationsEvent, NotificationsState>
    implements NotificationsBloc {}

class MockNotificationBadgeBloc
    extends MockBloc<NotificationBadgeEvent, NotificationBadgeState>
    implements NotificationBadgeBloc {}
