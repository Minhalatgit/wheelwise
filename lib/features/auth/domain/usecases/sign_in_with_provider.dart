import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/social_provider.dart';
import '../entities/social_sign_in_result.dart';
import '../repositories/auth_repository.dart';

/// Signs in with Google or Apple.
class SignInWithProvider
    implements UseCase<SocialSignInResult, SignInWithProviderParams> {
  const SignInWithProvider(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<SocialSignInResult>> call(SignInWithProviderParams params) =>
      _repository.signInWithProvider(params.provider);
}

final class SignInWithProviderParams extends Equatable {
  const SignInWithProviderParams(this.provider);

  final SocialProvider provider;

  @override
  List<Object?> get props => [provider];
}
