import 'dart:io';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Connection to the local Supabase (`supabase start`) for integration tests.
///
/// Set these from `supabase status` before running
/// `fvm flutter test --tags integration`:
/// * `SUPABASE_TEST_URL` (default `http://127.0.0.1:54321`)
/// * `SUPABASE_TEST_PUBLISHABLE_KEY`
/// * `SUPABASE_TEST_SECRET_KEY`: the **local** secret/service-role key. Test
///   code only; it must never appear in `lib/`.
abstract final class LocalSupabase {
  static String get url =>
      Platform.environment['SUPABASE_TEST_URL'] ?? 'http://127.0.0.1:54321';

  static String? get publishableKey =>
      Platform.environment['SUPABASE_TEST_PUBLISHABLE_KEY'];

  static String? get secretKey =>
      Platform.environment['SUPABASE_TEST_SECRET_KEY'];

  /// A reason to skip integration tests, or `null` when configured.
  static String? get skipReason => publishableKey == null || secretKey == null
      ? 'Set SUPABASE_TEST_PUBLISHABLE_KEY and SUPABASE_TEST_SECRET_KEY '
            '(values from `supabase status`).'
      : null;

  /// A client with no signed-in user (the `anon` role).
  static SupabaseClient anonymousClient() => SupabaseClient(
    url,
    publishableKey!,
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );

  /// A client with the local secret key (bypasses RLS). Test code only, for
  /// checking what is left in the database.
  static SupabaseClient serviceClient() => _adminClient();

  static SupabaseClient _adminClient() => SupabaseClient(
    url,
    secretKey!,
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
}

/// Deletes the auth user [userId] through the admin API, as the dashboard
/// and the `delete-account` Edge Function do. Their rows cascade.
Future<void> deleteTestUser(String userId) async {
  final admin = LocalSupabase._adminClient();
  try {
    await admin.auth.admin.deleteUser(userId);
  } finally {
    await admin.dispose();
  }
}

/// Creates a fresh, already-confirmed user through the admin API and returns
/// a client signed in as that user. Each call makes a new user, so tests
/// don't share data; `supabase db reset` clears them.
///
/// [metadata] is the sign-up metadata (`full_name`, `phone`,
/// `accepted_terms`) read by the `handle_new_user` trigger.
Future<SupabaseClient> createSignedInTestUser({
  Map<String, Object?> metadata = const {'full_name': 'Test User'},
}) async {
  final email =
      'test-${DateTime.now().microsecondsSinceEpoch}-'
      '${Random().nextInt(1 << 32)}@example.com';
  const password = 'integration-test-password';

  final admin = LocalSupabase._adminClient();
  try {
    await admin.auth.admin.createUser(
      AdminUserAttributes(
        email: email,
        password: password,
        emailConfirm: true,
        userMetadata: metadata,
      ),
    );
  } finally {
    await admin.dispose();
  }

  final client = LocalSupabase.anonymousClient();
  await client.auth.signInWithPassword(email: email, password: password);
  return client;
}
