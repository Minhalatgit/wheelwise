import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

/// Step 3 of "Forgot password?": sets the new password, then signs out so
/// the user signs in again with it.
///
/// Signing out always clears the session on the device; if telling the
/// server fails afterwards, the password change still counts as done.
class ResetPassword implements UseCase<void, ResetPasswordParams> {
  const ResetPassword(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<void>> call(ResetPasswordParams params) async {
    final result = await _repository.updatePassword(params.newPassword);
    switch (result) {
      case Success():
        await _repository.signOut();
        return result;
      case Err():
        return result;
    }
  }
}

final class ResetPasswordParams extends Equatable {
  const ResetPasswordParams(this.newPassword);

  final String newPassword;

  /// Keeps the password out of `toString()` (and so out of logs).
  @override
  bool get stringify => false;

  @override
  List<Object?> get props => [newPassword];
}
