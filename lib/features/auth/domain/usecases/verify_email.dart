import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

/// Checks the 6-digit code emailed at sign-up. On success the user is
/// signed in.
class VerifyEmail implements UseCase<void, VerifyEmailParams> {
  const VerifyEmail(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<void>> call(VerifyEmailParams params) => _repository
      .verifyEmail(email: params.email.trim(), code: params.code.trim());
}

final class VerifyEmailParams extends Equatable {
  const VerifyEmailParams({required this.email, required this.code});

  final String email;
  final String code;

  @override
  List<Object?> get props => [email, code];
}
