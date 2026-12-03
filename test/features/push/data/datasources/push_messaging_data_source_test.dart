import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/features/push/data/datasources/push_messaging_data_source.dart';
import 'package:wheelwise/features/push/data/models/push_message_model.dart';

import '../../../../helpers/mocks/push_mocks.dart';

void main() {
  late MockFirebaseMessaging messaging;

  RemoteMessage remote(String id) =>
      RemoteMessage(data: {'type': 'monthly_summary', 'notification_id': id});
  PushMessageModel model(String id) =>
      PushMessageModel(type: 'monthly_summary', notificationId: id);

  FirebasePushMessagingDataSource source() => FirebasePushMessagingDataSource(
    messaging,
    onMessage: Stream.value(remote('front')),
    onMessageOpened: Stream.value(remote('tapped')),
  );

  setUp(() => messaging = MockFirebaseMessaging());

  test('registers and turns Firebase errors into ours', () async {
    when(() => messaging.register()).thenAnswer((_) async {});
    await source().register();
    verify(() => messaging.register()).called(1);

    when(() => messaging.unregister())
        .thenThrow(FirebaseException(plugin: 'messaging'));
    await expectLater(source().unregister(), throwsA(isA<ServerException>()));
  });

  test('exposes the registration IDs', () {
    when(() => messaging.onRegistered).thenAnswer((_) => Stream.value('id'));
    expect(source().registrations, emits('id'));
  });

  test('emits the launch message once, then tapped messages', () async {
    when(() => messaging.getInitialMessage())
        .thenAnswer((_) async => remote('launch'));
    final dataSource = source();

    expect(await dataSource.openedMessages().toList(), [
      model('launch'),
      model('tapped'),
    ]);
    verify(() => messaging.getInitialMessage()).called(1);
  });

  test('maps foreground messages', () {
    expect(source().foregroundMessages(), emits(model('front')));
  });

  test('the disabled source does nothing', () async {
    const disabled = DisabledPushMessagingDataSource();

    expect(disabled.isSupported, isFalse);
    await disabled.requestPermission();
    await disabled.register();
    await disabled.unregister();
    expect(await disabled.openedMessages().isEmpty, isTrue);
    expect(await disabled.foregroundMessages().isEmpty, isTrue);
    expect(await disabled.registrations.isEmpty, isTrue);
  });
}
