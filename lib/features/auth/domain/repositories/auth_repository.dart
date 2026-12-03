import '../../../../core/result/result.dart';
import '../entities/auth_user.dart';
import '../entities/sign_in_result.dart';
import '../entities/social_provider.dart';
import '../entities/social_sign_in_result.dart';

abstract interface class AuthRepository {
  /// The signed-in user, or `null` when signed out. Emits the current value
  /// first, then every change.
  Stream<AuthUser?> watchAuthUser();

  Future<Result<SignInResult>> signIn({
    required String email,
    required String password,
  });

  /// Signs in with [provider]'s native sheet, creating the account on first
  /// use.
  Future<Result<SocialSignInResult>> signInWithProvider(
    SocialProvider provider,
  );

  /// Creates an account. Supabase emails a 6-digit code that
  /// [verifyEmail] checks; no session exists until then.
  Future<Result<void>> signUp({
    required String fullName,
    required String email,
    required String? phone,
    required String password,
    required bool acceptedTerms,
  });

  /// Checks the 6-digit sign-up code. On success the user is signed in.
  Future<Result<void>> verifyEmail({
    required String email,
    required String code,
  });

  /// Emails a new sign-up code.
  Future<Result<void>> resendSignUpCode(String email);

  /// Emails a 6-digit password reset code. Succeeds even when no account
  /// uses [email], so the result doesn't reveal who has an account.
  Future<Result<void>> sendPasswordResetCode(String email);

  /// Checks the 6-digit reset code. On success the user has a session that
  /// allows [updatePassword].
  Future<Result<void>> verifyPasswordResetCode({
    required String email,
    required String code,
  });

  /// Sets a new password for the signed-in user.
  Future<Result<void>> updatePassword(String newPassword);

  Future<Result<void>> signOut();
}
