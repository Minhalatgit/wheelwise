import 'dart:developer';

import '../../../../core/error/repository_guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/entities/sign_in_result.dart';
import '../../domain/entities/social_provider.dart';
import '../../domain/entities/social_sign_in_result.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';
import '../datasources/social_credential_data_source.dart';
import '../models/social_credential_response.dart';

final class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._remote, this._social);

  final AuthRemoteDataSource _remote;
  final SocialCredentialDataSource _social;

  /// Errors on Supabase's auth stream (e.g. a token refresh that failed
  /// offline) don't change who is signed in, so they are logged and skipped.
  @override
  Stream<AuthUser?> watchAuthUser() => _remote
      .watchAuthUser()
      .map((model) => model?.toEntity())
      .handleError(
        (Object e, StackTrace s) =>
            log('Auth state stream error', error: e, stackTrace: s),
      );

  @override
  Future<Result<SignInResult>> signIn({
    required String email,
    required String password,
  }) => guardResult(() async {
    final confirmed = await _remote.signIn(email: email, password: password);
    return confirmed ? SignInResult.signedIn : SignInResult.emailNotConfirmed;
  });

  @override
  Future<Result<SocialSignInResult>> signInWithProvider(
    SocialProvider provider,
  ) => guardResult(() async {
    final response = await _social.requestCredential(provider);
    switch (response) {
      case SocialCredentialCancelled():
        return SocialSignInResult.cancelled;
      case SocialCredentialUnavailable():
        return SocialSignInResult.unavailable;
      case SocialCredential():
        final enabled = await _remote.signInWithIdToken(
          provider: provider,
          idToken: response.idToken,
          rawNonce: response.rawNonce,
        );
        if (!enabled) return SocialSignInResult.unavailable;
        await _completeProfile(response.fullName);
        return SocialSignInResult.signedIn;
    }
  });

  /// The user is already signed in here, so a failure to fill in the profile
  /// must not be reported as a failed sign-in.
  Future<void> _completeProfile(String? fullName) async {
    try {
      await _remote.completeSocialProfile(fullName: fullName);
    } on Exception catch (e, stackTrace) {
      log(
        'Completing the social profile failed',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<Result<void>> signUp({
    required String fullName,
    required String email,
    required String? phone,
    required String password,
    required bool acceptedTerms,
  }) => guardResult(
    () => _remote.signUp(
      fullName: fullName,
      email: email,
      phone: phone,
      password: password,
      acceptedTerms: acceptedTerms,
    ),
  );

  @override
  Future<Result<void>> verifyEmail({
    required String email,
    required String code,
  }) => guardResult(() => _remote.verifyEmail(email: email, code: code));

  @override
  Future<Result<void>> resendSignUpCode(String email) =>
      guardResult(() => _remote.resendSignUpCode(email));

  @override
  Future<Result<void>> sendPasswordResetCode(String email) =>
      guardResult(() => _remote.sendPasswordResetCode(email));

  @override
  Future<Result<void>> verifyPasswordResetCode({
    required String email,
    required String code,
  }) => guardResult(
    () => _remote.verifyPasswordResetCode(email: email, code: code),
  );

  @override
  Future<Result<void>> updatePassword(String newPassword) =>
      guardResult(() => _remote.updatePassword(newPassword));

  @override
  Future<Result<void>> signOut() => guardResult(_remote.signOut);
}
