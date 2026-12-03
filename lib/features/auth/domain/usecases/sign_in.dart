import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/sign_in_result.dart';
import '../repositories/auth_repository.dart';

/// Signs in with email and password.
///
/// If the account's email was never verified, a fresh sign-up code is sent
/// (the first one may have expired) and [SignInResult.emailNotConfirmed] is
/// returned so the user can enter it. A failure to send that code is not
/// reported here: the verify screen offers "Resend code".
class SignIn implements UseCase<SignInResult, SignInParams> {
  const SignIn(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<SignInResult>> call(SignInParams params) async {
    final email = params.email.trim();
    final result = await _repository.signIn(
      email: email,
      password: params.password,
    );
    switch (result) {
      case Success(data: SignInResult.emailNotConfirmed):
        await _repository.resendSignUpCode(email);
        return result;
      case Success() || Err():
        return result;
    }
  }
}

final class SignInParams extends Equatable {
  const SignInParams({required this.email, required this.password});

  final String email;
  final String password;

  /// Keeps the password out of `toString()` (and so out of logs).
  @override
  bool get stringify => false;

  @override
  List<Object?> get props => [email, password];
}
