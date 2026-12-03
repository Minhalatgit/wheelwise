import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/auth/domain/entities/social_provider.dart';
import 'package:wheelwise/features/auth/domain/entities/social_sign_in_result.dart';
import 'package:wheelwise/features/auth/domain/usecases/sign_in_with_provider.dart';

import '../../../../helpers/mocks/auth_mocks.dart';

void main() {
  late MockAuthRepository repository;

  setUp(() => repository = MockAuthRepository());

  for (final Result<SocialSignInResult> result in const [
    Success(SocialSignInResult.signedIn),
    Success(SocialSignInResult.cancelled),
    Success(SocialSignInResult.unavailable),
    Err(NetworkFailure()),
  ]) {
    test('returns the repository result: $result', () async {
      when(() => repository.signInWithProvider(SocialProvider.apple))
          .thenAnswer((_) async => result);

      expect(
        await SignInWithProvider(repository)(
          const SignInWithProviderParams(SocialProvider.apple),
        ),
        result,
      );
    });
  }
}
