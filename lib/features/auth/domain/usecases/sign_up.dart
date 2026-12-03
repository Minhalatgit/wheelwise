import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

/// Creates an account. The user must have accepted the Terms and Privacy
/// Policy. Name and email are trimmed; a blank phone is sent as none.
class SignUp implements UseCase<void, SignUpParams> {
  const SignUp(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<void>> call(SignUpParams params) async {
    if (!params.acceptedTerms) {
      return const Err(ValidationFailure(ValidationReason.invalidInput));
    }
    final phone = params.phone?.trim();
    return _repository.signUp(
      fullName: params.fullName.trim(),
      email: params.email.trim(),
      phone: phone == null || phone.isEmpty ? null : phone,
      password: params.password,
      acceptedTerms: true,
    );
  }
}

final class SignUpParams extends Equatable {
  const SignUpParams({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.password,
    required this.acceptedTerms,
  });

  final String fullName;
  final String email;
  final String? phone;
  final String password;
  final bool acceptedTerms;

  /// Keeps the password out of `toString()` (and so out of logs).
  @override
  bool get stringify => false;

  @override
  List<Object?> get props => [fullName, email, phone, password, acceptedTerms];
}
