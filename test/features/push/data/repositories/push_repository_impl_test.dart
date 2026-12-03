import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/push/data/repositories/push_repository_impl.dart';

import '../../../../helpers/mocks/push_mocks.dart';

void main() {
  late MockPushMessagingDataSource messaging;
  late MockDeviceTokenRemoteDataSource tokens;
  late MockPushPromptLocalDataSource prompt;
  late PushRepositoryImpl repository;

  setUp(() {
    messaging = MockPushMessagingDataSource();
    tokens = MockDeviceTokenRemoteDataSource();
    prompt = MockPushPromptLocalDataSource();
    when(() => prompt.wasAsked()).thenAnswer((_) async => false);
    when(() => prompt.markAsked()).thenAnswer((_) async {});
    when(() => messaging.requestPermission()).thenAnswer((_) async {});
    repository = PushRepositoryImpl(
      messaging,
      tokens,
      prompt,
      platform: 'android',
      unregisterTimeout: const Duration(milliseconds: 10),
    );
    when(() => messaging.isSupported).thenReturn(true);
    when(() => messaging.register()).thenAnswer((_) async {});
    when(() => messaging.unregister()).thenAnswer((_) async {});
    when(() => tokens.save('t', platform: 'android')).thenAnswer((_) async {});
    when(() => tokens.delete('t')).thenAnswer((_) async {});
  });

  test('asks for permission and remembers it', () async {
    expect(await repository.requestPermissionOnce(), isA<Success<void>>());
    verifyInOrder([
      () => messaging.requestPermission(),
      () => prompt.markAsked(),
    ]);
  });

  test('does not ask a second time, or where push is off', () async {
    when(() => prompt.wasAsked()).thenAnswer((_) async => true);
    await repository.requestPermissionOnce();
    when(() => prompt.wasAsked()).thenAnswer((_) async => false);
    when(() => messaging.isSupported).thenReturn(false);
    await repository.requestPermissionOnce();

    verifyNever(() => messaging.requestPermission());
  });

  test('asks again next time if the prompt failed', () async {
    when(() => messaging.requestPermission())
        .thenThrow(const ServerException());

    expect(await repository.requestPermissionOnce(), isA<Err<void>>());
    verifyNever(() => prompt.markAsked());
  });

  test('registers the device', () async {
    expect(await repository.registerDevice(), isA<Success<void>>());
    verify(() => messaging.register()).called(1);
  });

  test('exposes the device IDs', () {
    when(() => messaging.registrations).thenAnswer((_) => Stream.value('t'));
    expect(repository.watchDeviceIds(), emits('t'));
  });

  test('saves the ID', () async {
    expect(await repository.saveDeviceId('t'), isA<Success<void>>());
    verify(() => tokens.save('t', platform: 'android')).called(1);
  });

  test('maps a failed save', () async {
    when(() => tokens.save('t', platform: 'android'))
        .thenThrow(const NetworkException());

    expect(
      await repository.saveDeviceId('t'),
      const Err<void>(NetworkFailure()),
    );
  });

  test('deletes the saved row, then unregisters', () async {
    await repository.saveDeviceId('t');

    expect(await repository.unregisterDevice(), isA<Success<void>>());
    verifyInOrder([() => tokens.delete('t'), () => messaging.unregister()]);
  });

  test('only unregisters when no ID was saved', () async {
    await repository.unregisterDevice();

    verifyNever(() => tokens.delete(any()));
    verify(() => messaging.unregister()).called(1);
  });

  test('still unregisters when the row delete hangs', () async {
    when(() => tokens.delete('t')).thenAnswer((_) => Completer<void>().future);
    await repository.saveDeviceId('t');

    expect(await repository.unregisterDevice(), isA<Err<void>>());
    verify(() => messaging.unregister()).called(1);
  });

  test('does nothing on unregister where push is off', () async {
    when(() => messaging.isSupported).thenReturn(false);

    expect(await repository.unregisterDevice(), isA<Success<void>>());
    verifyNever(() => messaging.unregister());
  });
}
