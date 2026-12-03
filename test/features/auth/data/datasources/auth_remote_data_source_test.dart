@Tags(['integration'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:wheelwise/features/auth/data/models/auth_user_model.dart';
import 'package:wheelwise/features/auth/domain/entities/social_provider.dart';

import '../../../../helpers/supabase_test_user.dart';

/// Runs [AuthRemoteDataSourceImpl] against local Supabase (`supabase start`),
/// with the variables described in `test/helpers/supabase_test_user.dart`.
///
/// Emails go to the local Mailpit (`SUPABASE_TEST_MAILPIT_URL`, default
/// `http://127.0.0.1:54324`). The 6-digit code is read from the email when
/// the email templates in `supabase/templates/` are loaded; otherwise (an
/// instance started before they existed) a fresh code is made with the admin
/// API's `generateLink`, which replaces the emailed one.
void main() {
  final skip = LocalSupabase.skipReason;
  const password = 'integration-pass-1';

  late SupabaseClient client;
  late SupabaseClient admin;
  late AuthRemoteDataSourceImpl dataSource;

  String newEmail() =>
      'auth-${DateTime.now().microsecondsSinceEpoch}-'
      '${Random().nextInt(1 << 32)}@example.com';

  setUp(() {
    if (skip != null) return;
    // Like the app's client: PKCE flow with storage for the code verifier.
    client = SupabaseClient(
      LocalSupabase.url,
      LocalSupabase.publishableKey!,
      authOptions: AuthClientOptions(
        autoRefreshToken: false,
        pkceAsyncStorage: _MemoryStorage(),
      ),
    );
    admin = SupabaseClient(
      LocalSupabase.url,
      LocalSupabase.secretKey!,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    dataSource = AuthRemoteDataSourceImpl(client);
  });

  tearDown(() async {
    if (skip != null) return;
    await client.dispose();
    await admin.dispose();
  });

  Future<String> createConfirmedUser() async {
    final email = newEmail();
    await admin.auth.admin.createUser(
      AdminUserAttributes(email: email, password: password, emailConfirm: true),
    );
    return email;
  }

  Future<String> signUp(String email) async {
    await dataSource.signUp(
      fullName: 'Ayesha Khan',
      email: email,
      phone: '0300 1234567',
      password: password,
      acceptedTerms: true,
    );
    return email;
  }

  group('sign up and verify email', skip: skip, () {
    test('creates the profile from the metadata, without a session', () async {
      final email = await signUp(newEmail());

      expect(client.auth.currentSession, isNull);
      expect(await _Mailpit.messageCount(email), greaterThan(0));

      final users = await admin.auth.admin.listUsers(perPage: 1000);
      final user = users.firstWhere((u) => u.email == email);
      expect(user.emailConfirmedAt, isNull);
      final profile = await admin
          .from('profiles')
          .select()
          .eq('id', user.id)
          .single();
      expect(profile['full_name'], 'Ayesha Khan');
      expect(profile['phone'], '0300 1234567');
      expect(profile['accepted_terms_at'], isNotNull);
    });

    test('leaves out a missing phone', () async {
      final email = newEmail();
      await dataSource.signUp(
        fullName: 'No Phone',
        email: email,
        phone: null,
        password: password,
        acceptedTerms: true,
      );

      final users = await admin.auth.admin.listUsers(perPage: 1000);
      final user = users.firstWhere((u) => u.email == email);
      expect(user.userMetadata, isNot(contains('phone')));
      final profile = await admin
          .from('profiles')
          .select('phone')
          .eq('id', user.id)
          .single();
      expect(profile['phone'], isNull);
    });

    test('signIn reports an unverified email instead of throwing', () async {
      final email = await signUp(newEmail());

      expect(await dataSource.signIn(email: email, password: password), false);
      expect(client.auth.currentSession, isNull);
    });

    test('the emailed code verifies the email and signs in', () async {
      final email = await signUp(newEmail());
      final code = await _signUpCode(admin, email, password);

      final users = dataSource.watchAuthUser().where((u) => u != null);
      await dataSource.verifyEmail(email: email, code: code);

      final user = await users.first.timeout(const Duration(seconds: 5));
      expect(user, isA<AuthUserModel>().having((u) => u.email, 'email', email));
      expect(client.auth.currentSession, isNotNull);

      await dataSource.signOut();
      expect(await dataSource.signIn(email: email, password: password), true);
    });

    test('a wrong code is an AuthenticationException', () async {
      final email = await signUp(newEmail());

      await expectLater(
        dataSource.verifyEmail(email: email, code: '000000'),
        throwsA(isA<AuthenticationException>()),
      );
    });

    test('resendSignUpCode emails a new code', () async {
      final email = await signUp(newEmail());
      final before = await _Mailpit.messageCount(email);
      // Local Supabase allows one email per second per address.
      await Future<void>.delayed(const Duration(milliseconds: 1100));

      await dataSource.resendSignUpCode(email);

      expect(
        await _Mailpit.messageCount(email, atLeast: before + 1),
        before + 1,
      );
    });

    test('signing up with a registered email fails', () async {
      final email = await createConfirmedUser();

      await expectLater(signUp(email), throwsA(isA<AuthenticationException>()));
    });
  });

  group('sign in and out', skip: skip, () {
    test('a correct password signs in', () async {
      final email = await createConfirmedUser();

      expect(await dataSource.signIn(email: email, password: password), true);
      expect(client.auth.currentUser?.email, email);
    });

    test('a wrong password is an AuthenticationException', () async {
      final email = await createConfirmedUser();

      await expectLater(
        dataSource.signIn(email: email, password: 'wrong-password'),
        throwsA(isA<AuthenticationException>()),
      );
    });

    test('signOut clears the user', () async {
      final email = await createConfirmedUser();
      await dataSource.signIn(email: email, password: password);

      final signedOut = dataSource
          .watchAuthUser()
          .skip(1)
          .firstWhere((u) => u == null);
      await dataSource.signOut();

      expect(await signedOut.timeout(const Duration(seconds: 5)), isNull);
      expect(client.auth.currentSession, isNull);
    });
  });

  group('forgot password', skip: skip, () {
    test('resets the password with the emailed code', () async {
      final email = await createConfirmedUser();
      const newPassword = 'integration-pass-2';

      await dataSource.sendPasswordResetCode(email);
      expect(await _Mailpit.messageCount(email), greaterThan(0));
      final code = await _recoveryCode(admin, email);

      await dataSource.verifyPasswordResetCode(email: email, code: code);
      expect(client.auth.currentUser?.email, email);
      await dataSource.updatePassword(newPassword);
      await dataSource.signOut();

      expect(
        await dataSource.signIn(email: email, password: newPassword),
        true,
      );
      await dataSource.signOut();
      await expectLater(
        dataSource.signIn(email: email, password: password),
        throwsA(isA<AuthenticationException>()),
      );
    });

    test('a wrong reset code is an AuthenticationException', () async {
      final email = await createConfirmedUser();
      await dataSource.sendPasswordResetCode(email);

      await expectLater(
        dataSource.verifyPasswordResetCode(email: email, code: '000000'),
        throwsA(isA<AuthenticationException>()),
      );
    });

    test('an unknown email does not reveal that it has no account', () async {
      await expectLater(
        dataSource.sendPasswordResetCode(newEmail()),
        completes,
      );
    });
  });

  group('social sign-in', () {
    Future<Map<String, dynamic>> profile(SupabaseClient user) =>
        user.from('profiles').select().single();

    Future<SupabaseClient> socialUser(Map<String, Object?> metadata) async {
      final user = await createSignedInTestUser(metadata: metadata);
      addTearDown(user.dispose);
      return user;
    }

    test('a made-up ID token never signs in', () async {
      bool? enabled;
      try {
        enabled = await dataSource.signInWithIdToken(
          provider: SocialProvider.google,
          idToken: 'not-a-token',
          rawNonce: 'nonce',
        );
      } on AuthenticationException {
        enabled = null;
      }

      expect(enabled, isNot(true));
      expect(client.auth.currentSession, isNull);
    }, skip: skip);

    test('completing the profile records terms and a missing name', () async {
      final user = await socialUser(const {});

      await AuthRemoteDataSourceImpl(user)
          .completeSocialProfile(fullName: ' Ali Khan ');

      final row = await profile(user);
      expect(row['full_name'], 'Ali Khan');
      expect(row['accepted_terms_at'], isNotNull);
    }, skip: skip);

    test('completing the profile overwrites nothing', () async {
      final user = await socialUser(const {
        'full_name': 'Sara',
        'accepted_terms': 'true',
      });
      final before = await profile(user);

      await AuthRemoteDataSourceImpl(user)
          .completeSocialProfile(fullName: 'Other');

      final after = await profile(user);
      expect(after['full_name'], 'Sara');
      expect(after['accepted_terms_at'], before['accepted_terms_at']);
    }, skip: skip);

    test('completing a profile needs a session', () async {
      await expectLater(
        dataSource.completeSocialProfile(),
        throwsA(isA<AuthenticationException>()),
      );
    }, skip: skip);
  });
}

/// The sign-up code from the latest email, or a fresh one from the admin API.
Future<String> _signUpCode(
  SupabaseClient admin,
  String email,
  String password,
) async =>
    await _Mailpit.latestCode(email) ??
    (await admin.auth.admin.generateLink(
      type: GenerateLinkType.signup,
      email: email,
      password: password,
    )).properties.emailOtp;

/// The reset code from the latest email, or a fresh one from the admin API.
Future<String> _recoveryCode(SupabaseClient admin, String email) async =>
    await _Mailpit.latestCode(email) ??
    (await admin.auth.admin.generateLink(
      type: GenerateLinkType.recovery,
      email: email,
    )).properties.emailOtp;

/// In-memory PKCE storage; the app uses `SharedPreferences`.
final class _MemoryStorage extends GotrueAsyncStorage {
  final _items = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => _items[key];

  @override
  Future<void> setItem({required String key, required String value}) async =>
      _items[key] = value;

  @override
  Future<void> removeItem({required String key}) async => _items.remove(key);
}

/// Reads the local Mailpit inbox through its REST API.
abstract final class _Mailpit {
  static String get _url =>
      Platform.environment['SUPABASE_TEST_MAILPIT_URL'] ??
      'http://127.0.0.1:54324';

  static final _code = RegExp(r'\b(\d{6})\b');

  static Future<Map<String, dynamic>> _get(String path) async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse('$_url$path'));
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      return jsonDecode(body) as Map<String, dynamic>;
    } finally {
      client.close();
    }
  }

  static Future<List<Map<String, dynamic>>> _messages(String email) async {
    final query = Uri.encodeQueryComponent('to:"$email"');
    final result = await _get('/api/v1/search?query=$query');
    return (result['messages'] as List).cast<Map<String, dynamic>>();
  }

  /// Emails sent to [email], polling briefly until there are [atLeast].
  static Future<int> messageCount(String email, {int atLeast = 1}) async {
    for (var i = 0; i < 20; i++) {
      final count = (await _messages(email)).length;
      if (count >= atLeast) return count;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    return (await _messages(email)).length;
  }

  /// The 6-digit code in the newest email to [email], if it has one.
  static Future<String?> latestCode(String email) async {
    await messageCount(email);
    final messages = await _messages(email);
    if (messages.isEmpty) return null;
    final message = await _get('/api/v1/message/${messages.first['ID']}');
    return _code.firstMatch(message['Text'] as String? ?? '')?.group(1);
  }
}
