import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/auth/domain/entities/sign_in_result.dart';
import 'package:wheelwise/features/auth/domain/usecases/sign_in.dart';

import '../../../../helpers/mocks/auth_mocks.dart';

void main() {
  late MockAuthRepository repository;
  late SignIn useCase;

  const params = SignInParams(
    email: '  ali@example.com ',
    password: 'secret12',
  );

  setUp(() {
    repository = MockAuthRepository();
    useCase = SignIn(repository);
  });

  void stubSignIn(Result<SignInResult> result) => when(
    () => repository.signIn(email: 'ali@example.com', password: 'secret12'),
  ).thenAnswer((_) async => result);

  test('signs in with the trimmed email', () async {
    stubSignIn(const Success(SignInResult.signedIn));

    expect(await useCase(params), const Success(SignInResult.signedIn));
    verifyNever(() => repository.resendSignUpCode(any()));
  });

  test('sends a fresh code when the email is not confirmed', () async {
    stubSignIn(const Success(SignInResult.emailNotConfirmed));
    when(() => repository.resendSignUpCode('ali@example.com'))
        .thenAnswer((_) async => const Success<void>(null));

    expect(
      await useCase(params),
      const Success(SignInResult.emailNotConfirmed),
    );
    verify(() => repository.resendSignUpCode('ali@example.com')).called(1);
  });

  test('still reports emailNotConfirmed when resending fails', () async {
    stubSignIn(const Success(SignInResult.emailNotConfirmed));
    when(() => repository.resendSignUpCode('ali@example.com'))
        .thenAnswer((_) async => const Err(NetworkFailure()));

    expect(
      await useCase(params),
      const Success(SignInResult.emailNotConfirmed),
    );
  });

  test('passes failures through', () async {
    stubSignIn(const Err(AuthenticationFailure()));

    expect(
      await useCase(params),
      const Err<SignInResult>(AuthenticationFailure()),
    );
  });
}
