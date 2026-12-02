import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

/// Emails a new sign-up verification code.
class ResendSignUpCode implements UseCase<void, ResendSignUpCodeParams> {
  const ResendSignUpCode(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<void>> call(ResendSignUpCodeParams params) =>
      _repository.resendSignUpCode(params.email.trim());
}

final class ResendSignUpCodeParams extends Equatable {
  const ResendSignUpCodeParams(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}
