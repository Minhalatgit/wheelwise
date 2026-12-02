import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/supabase_guard.dart';
import '../models/auth_user_model.dart';

/// Supabase Auth: email/password accounts with 6-digit email codes.
abstract interface class AuthRemoteDataSource {
  /// The signed-in user (`null` when signed out): the current value first,
  /// then every change. Supabase's own stream errors (e.g. a failed token
  /// refresh) are passed on unchanged.
  Stream<AuthUserModel?> watchAuthUser();

  /// Returns `false`, without throwing, when the password is right but the
  /// email has not been verified yet.
  Future<bool> signIn({required String email, required String password});

  /// Sends the metadata keys the `handle_new_user` trigger reads:
  /// `full_name`, `phone` (only when given) and `accepted_terms`.
  Future<void> signUp({
    required String fullName,
    required String email,
    required String? phone,
    required String password,
    required bool acceptedTerms,
  });

  Future<void> verifyEmail({required String email, required String code});

  Future<void> resendSignUpCode(String email);

  Future<void> sendPasswordResetCode(String email);

  Future<void> verifyPasswordResetCode({
    required String email,
    required String code,
  });

  Future<void> updatePassword(String newPassword);

  Future<void> signOut();
}

final class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  const AuthRemoteDataSourceImpl(this._client);

  final SupabaseClient _client;

  /// Supabase Auth error code for a correct password on an unverified email.
  static const _emailNotConfirmedCode = 'email_not_confirmed';

  /// HTTP status Supabase Auth uses for rate limits (e.g. too many emails).
  static const _tooManyRequestsStatus = '429';

  GoTrueClient get _auth => _client.auth;

  /// [guardSupabase], except that rate limits become [ServerException]
  /// instead of [AuthenticationException], so the user isn't told their
  /// password or code is wrong when they only have to wait.
  Future<T> _guard<T>(Future<T> Function() call) => guardSupabase(() async {
    try {
      return await call();
    } on AuthException catch (e) {
      if (e.statusCode == _tooManyRequestsStatus) {
        throw ServerException(e.message);
      }
      rethrow;
    }
  });

  @override
  Stream<AuthUserModel?> watchAuthUser() =>
      _auth.onAuthStateChange.map((state) {
        final user = state.session?.user;
        return user == null ? null : AuthUserModel.fromJson(user.toJson());
      });

  @override
  Future<bool> signIn({required String email, required String password}) =>
      _guard(() async {
        try {
          await _auth.signInWithPassword(email: email, password: password);
          return true;
        } on AuthApiException catch (e) {
          if (e.code == _emailNotConfirmedCode) return false;
          rethrow;
        }
      });

  @override
  Future<void> signUp({
    required String fullName,
    required String email,
    required String? phone,
    required String password,
    required bool acceptedTerms,
  }) => _guard(
    () => _auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'phone': ?phone,
        'accepted_terms': acceptedTerms.toString(),
      },
    ),
  );

  @override
  Future<void> verifyEmail({required String email, required String code}) =>
      _guard(
        () => _auth.verifyOTP(email: email, token: code, type: OtpType.email),
      );

  @override
  Future<void> resendSignUpCode(String email) =>
      _guard(() => _auth.resend(email: email, type: OtpType.signup));

  @override
  Future<void> sendPasswordResetCode(String email) =>
      _guard(() => _auth.resetPasswordForEmail(email));

  @override
  Future<void> verifyPasswordResetCode({
    required String email,
    required String code,
  }) => _guard(
    () => _auth.verifyOTP(email: email, token: code, type: OtpType.recovery),
  );

  @override
  Future<void> updatePassword(String newPassword) =>
      _guard(() => _auth.updateUser(UserAttributes(password: newPassword)));

  @override
  Future<void> signOut() => _guard(_auth.signOut);
}
