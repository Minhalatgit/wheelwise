import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/supabase_guard.dart';

abstract interface class DeviceTokenRemoteDataSource {
  /// Saves [token] for the signed-in user, taking it over from any other
  /// user who used this device before.
  Future<void> save(String token, {required String platform});

  Future<void> delete(String token);
}

final class DeviceTokenRemoteDataSourceImpl
    implements DeviceTokenRemoteDataSource {
  const DeviceTokenRemoteDataSourceImpl(this._client);

  final SupabaseClient _client;

  @override
  Future<void> save(String token, {required String platform}) =>
      guardSupabase(() async {
        await _client.rpc<void>(
          'register_device_token',
          params: {'p_token': token, 'p_platform': platform},
        );
      });

  @override
  Future<void> delete(String token) => guardSupabase(() async {
    await _client.from('device_tokens').delete().eq('token', token);
  });
}
