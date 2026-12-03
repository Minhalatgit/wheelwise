import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/notifications/domain/entities/notification_type.dart';
import 'package:wheelwise/features/push/domain/entities/push_message.dart';
import 'package:wheelwise/features/push/domain/usecases/register_device.dart';
import 'package:wheelwise/features/push/domain/usecases/request_push_permission.dart';
import 'package:wheelwise/features/push/domain/usecases/save_device_id.dart';
import 'package:wheelwise/features/push/domain/usecases/unregister_device.dart';
import 'package:wheelwise/features/push/domain/usecases/watch_device_ids.dart';
import 'package:wheelwise/features/push/domain/usecases/watch_foreground_pushes.dart';
import 'package:wheelwise/features/push/domain/usecases/watch_opened_pushes.dart';

import '../../../../helpers/mocks/push_mocks.dart';

void main() {
  late MockPushRepository repository;
  const message = PushMessage(type: NotificationType.oilChangeDue);

  setUp(() => repository = MockPushRepository());

  test('requests permission once', () async {
    when(repository.requestPermissionOnce)
        .thenAnswer((_) async => const Success(null));
    await RequestPushPermission(repository)(const NoParams());
    verify(repository.requestPermissionOnce).called(1);
  });

  test('registers the device', () async {
    when(repository.registerDevice)
        .thenAnswer((_) async => const Success(null));
    expect(
      await RegisterDevice(repository)(const NoParams()),
      isA<Success<void>>(),
    );
    verify(repository.registerDevice).called(1);
  });

  test('unregisters the device', () async {
    when(repository.unregisterDevice)
        .thenAnswer((_) async => const Success(null));
    await UnregisterDevice(repository)(const NoParams());
    verify(repository.unregisterDevice).called(1);
  });

  test('saves the device ID', () async {
    when(() => repository.saveDeviceId('id'))
        .thenAnswer((_) async => const Success(null));
    await SaveDeviceId(repository)(const SaveDeviceIdParams('id'));
    verify(() => repository.saveDeviceId('id')).called(1);
  });

  test('exposes the repository streams', () {
    when(repository.watchDeviceIds).thenAnswer((_) => Stream.value('id'));
    when(repository.watchOpenedMessages)
        .thenAnswer((_) => Stream.value(message));
    when(repository.watchForegroundMessages)
        .thenAnswer((_) => Stream.value(message));

    expect(WatchDeviceIds(repository)(const NoParams()), emits('id'));
    expect(WatchOpenedPushes(repository)(const NoParams()), emits(message));
    expect(WatchForegroundPushes(repository)(const NoParams()), emits(message));
  });
}
