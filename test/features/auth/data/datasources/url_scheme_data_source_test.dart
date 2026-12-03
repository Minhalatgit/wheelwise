import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/auth/data/datasources/url_scheme_data_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(UrlSchemeDataSourceImpl.channelName);
  const dataSource = UrlSchemeDataSourceImpl(channel);

  void respond(Future<Object?>? Function(MethodCall)? handler) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, handler);

  tearDown(() => respond(null));

  test('is true only for a registered scheme', () async {
    respond((call) async => ['com.example.one']);

    expect(await dataSource.isRegistered('com.example.one'), isTrue);
    expect(await dataSource.isRegistered('com.example.two'), isFalse);
  });

  test('is false without the native side', () async {
    expect(await dataSource.isRegistered('com.example.one'), isFalse);
  });
}
