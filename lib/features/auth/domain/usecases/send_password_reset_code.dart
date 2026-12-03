import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

/// Step 1 of "Forgot password?": emails a 6-digit reset code.
class SendPasswordResetCode
    implements UseCase<void, SendPasswordResetCodeParams> {
  const SendPasswordResetCode(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<void>> call(SendPasswordResetCodeParams params) =>
      _repository.sendPasswordResetCode(params.email.trim());
}

final class SendPasswordResetCodeParams extends Equatable {
  const SendPasswordResetCodeParams(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}
