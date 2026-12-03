import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

/// Step 2 of "Forgot password?": checks the emailed code.
class VerifyPasswordResetCode
    implements UseCase<void, VerifyPasswordResetCodeParams> {
  const VerifyPasswordResetCode(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<void>> call(VerifyPasswordResetCodeParams params) =>
      _repository.verifyPasswordResetCode(
        email: params.email.trim(),
        code: params.code.trim(),
      );
}

final class VerifyPasswordResetCodeParams extends Equatable {
  const VerifyPasswordResetCodeParams({
    required this.email,
    required this.code,
  });

  final String email;
  final String code;

  @override
  List<Object?> get props => [email, code];
}
