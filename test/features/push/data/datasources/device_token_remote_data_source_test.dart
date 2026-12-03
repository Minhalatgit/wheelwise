@Tags(['integration'])
library;

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wheelwise/features/push/data/datasources/device_token_remote_data_source.dart';

import '../../../../helpers/supabase_test_user.dart';

void main() {
  group('device tokens', skip: LocalSupabase.skipReason, () {
    late SupabaseClient first;
    late SupabaseClient second;
    late String token;

    setUp(() async {
      first = await createSignedInTestUser();
      second = await createSignedInTestUser();
      token = 'device-${Random().nextInt(1 << 32)}';
    });

    tearDown(() async {
      await first.dispose();
      await second.dispose();
    });

    Future<List<Map<String, dynamic>>> rows(SupabaseClient client) =>
        client.from('device_tokens').select('token').eq('token', token);

    test('saves once, even when saved again', () async {
      final source = DeviceTokenRemoteDataSourceImpl(first);

      await source.save(token, platform: 'android');
      await source.save(token, platform: 'android');

      expect(await rows(first), hasLength(1));
      expect(await rows(second), isEmpty);
    });

    test('a device moves to the user who registers it last', () async {
      await DeviceTokenRemoteDataSourceImpl(first)
          .save(token, platform: 'android');
      await DeviceTokenRemoteDataSourceImpl(second)
          .save(token, platform: 'android');

      expect(await rows(first), isEmpty);
      expect(await rows(second), hasLength(1));
    });

    test('deletes only the caller\'s row', () async {
      final source = DeviceTokenRemoteDataSourceImpl(first);
      await source.save(token, platform: 'android');

      await DeviceTokenRemoteDataSourceImpl(second).delete(token);
      expect(await rows(first), hasLength(1));

      await source.delete(token);
      expect(await rows(first), isEmpty);
    });

    test('signed-out callers cannot register', () async {
      final anonymous = LocalSupabase.anonymousClient();
      addTearDown(anonymous.dispose);

      await expectLater(
        DeviceTokenRemoteDataSourceImpl(anonymous)
            .save(token, platform: 'android'),
        throwsA(isA<Exception>()),
      );
    });
  });
}
