import 'dart:developer';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/supabase_guard.dart';

abstract interface class AccountRemoteDataSource {
  /// Calls the `delete-account` Edge Function, which removes the user's
  /// storage files and deletes the auth user (database rows cascade), then
  /// clears the session on this device.
  Future<void> deleteAccount();
}

final class AccountRemoteDataSourceImpl implements AccountRemoteDataSource {
  const AccountRemoteDataSourceImpl(this._client);

  final SupabaseClient _client;

  static const _function = 'delete-account';

  @override
  Future<void> deleteAccount() async {
    await guardSupabase(
      () => _client.functions.invoke(_function, method: HttpMethod.post),
    );
    await _clearLocalSession();
  }

  /// The account is gone, so its session is useless. Supabase removes the
  /// session on the device before it calls the server, which is what emits
  /// the signed-out auth event; a failed server call doesn't matter here.
  Future<void> _clearLocalSession() async {
    try {
      await _client.auth.signOut(scope: SignOutScope.local);
    } on Exception catch (e, stackTrace) {
      log(
        'Sign-out after account deletion failed',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }
}
