import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/notifications/domain/entities/notification_type.dart';
import 'package:wheelwise/features/notifications/domain/usecases/mark_notification_read.dart';
import 'package:wheelwise/features/push/domain/usecases/save_device_id.dart';
import 'package:wheelwise/features/push/domain/entities/push_message.dart';
import 'package:wheelwise/features/push/presentation/bloc/push_bloc.dart';

import '../../../../helpers/mocks/notifications_mocks.dart';
import '../../../../helpers/mocks/push_mocks.dart';

void main() {
  late MockRegisterDevice register;
  late MockRequestPushPermission permission;
  late MockUnregisterDevice unregister;
  late MockWatchDeviceIds deviceIds;
  late MockSaveDeviceId save;
  late MockWatchOpenedPushes opened;
  late MockWatchForegroundPushes foreground;
  late MockMarkNotificationRead markRead;

  const message = PushMessage(
    type: NotificationType.monthlySummary,
    notificationId: 'n1',
  );

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const SaveDeviceIdParams(''));
    registerFallbackValue(const MarkNotificationReadParams(''));
  });

  setUp(() {
    register = MockRegisterDevice();
    permission = MockRequestPushPermission();
    when(() => permission(any())).thenAnswer((_) async => const Success(null));
    unregister = MockUnregisterDevice();
    deviceIds = MockWatchDeviceIds();
    save = MockSaveDeviceId();
    when(() => save(any())).thenAnswer((_) async => const Success(null));
    opened = MockWatchOpenedPushes();
    foreground = MockWatchForegroundPushes();
    markRead = MockMarkNotificationRead();
    when(() => register(any())).thenAnswer((_) async => const Success(null));
    when(() => unregister(any())).thenAnswer((_) async => const Success(null));
    when(() => markRead(any())).thenAnswer((_) async => const Success(null));
    when(() => deviceIds(any())).thenAnswer((_) => const Stream.empty());
    when(() => opened(any())).thenAnswer((_) => const Stream.empty());
    when(() => foreground(any())).thenAnswer((_) => const Stream.empty());
  });

  PushBloc build() => PushBloc(
    registerDevice: register,
    requestPermission: permission,
    unregisterDevice: unregister,
    watchDeviceIds: deviceIds,
    saveDeviceId: save,
    watchOpenedPushes: opened,
    watchForegroundPushes: foreground,
    markNotificationRead: markRead,
  );

  blocTest<PushBloc, PushState>(
    'registers and saves the device ID',
    setUp: () =>
        when(() => deviceIds(any())).thenAnswer((_) => Stream.value('id')),
    build: build,
    act: (bloc) => bloc.add(const PushStarted()),
    expect: () => <PushState>[],
    verify: (_) {
      verify(() => register(any())).called(1);
      verify(() => permission(any())).called(1);
      verify(() => save(const SaveDeviceIdParams('id'))).called(1);
    },
  );

  blocTest<PushBloc, PushState>(
    'reports a tapped push and marks it read',
    setUp: () =>
        when(() => opened(any())).thenAnswer((_) => Stream.value(message)),
    build: build,
    act: (bloc) => bloc.add(const PushStarted()),
    expect: () => const [PushOpened(message)],
    verify: (_) =>
        verify(() => markRead(const MarkNotificationReadParams('n1')))
            .called(1),
  );

  blocTest<PushBloc, PushState>(
    'reports a foreground push, even if registering failed',
    setUp: () {
      when(() => register(any()))
          .thenAnswer((_) async => const Err(NetworkFailure()));
      when(() => foreground(any())).thenAnswer((_) => Stream.value(message));
    },
    build: build,
    act: (bloc) => bloc.add(const PushStarted()),
    expect: () => const [PushReceived(message)],
  );

  blocTest<PushBloc, PushState>(
    'unregisters when stopped',
    build: build,
    seed: () => const PushReceived(message),
    act: (bloc) => bloc.add(const PushStopped()),
    expect: () => const [PushIdle()],
    verify: (_) => verify(() => unregister(any())).called(1),
  );
}
