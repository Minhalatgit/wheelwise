import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/app/config/env.dart';
import 'package:wheelwise/app/config/flavor.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> load(String mapboxToken) {
    final file =
        'SUPABASE_URL=http://localhost\n'
        'SUPABASE_PUBLISHABLE_KEY=key\n'
        'MAPBOX_ACCESS_TOKEN=$mapboxToken\n';
    binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      (_) async => ByteData.sublistView(utf8.encode(file)),
    );
    rootBundle.clear();
    return Env.load(Flavor.dev);
  }

  tearDown(
    () => binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      null,
    ),
  );

  test('a public Mapbox token is returned', () async {
    await load('pk.test');

    expect(Env.mapboxAccessToken, 'pk.test');
  });

  test('the Mapbox token is optional', () async {
    await load('');

    expect(Env.mapboxAccessToken, isNull);
  });

  test('a secret Mapbox token stops startup', () async {
    await expectLater(load('sk.test'), throwsStateError);
  });
}
