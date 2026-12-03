import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/auth/domain/usecases/reset_password.dart';

import '../../../../helpers/mocks/auth_mocks.dart';

void main() {
  late MockAuthRepository repository;
  late ResetPassword useCase;

  setUp(() {
    repository = MockAuthRepository();
    useCase = ResetPassword(repository);
  });

  test('updates the password, then signs out', () async {
    when(() => repository.updatePassword('newpass12'))
        .thenAnswer((_) async => const Success<void>(null));
    when(() => repository.signOut())
        .thenAnswer((_) async => const Success<void>(null));

    expect(
      await useCase(const ResetPasswordParams('newpass12')),
      const Success<void>(null),
    );
    verifyInOrder([
      () => repository.updatePassword('newpass12'),
      () => repository.signOut(),
    ]);
  });

  test('succeeds even when telling the server about sign-out fails', () async {
    when(() => repository.updatePassword('newpass12'))
        .thenAnswer((_) async => const Success<void>(null));
    when(() => repository.signOut())
        .thenAnswer((_) async => const Err(NetworkFailure()));

    expect(
      await useCase(const ResetPasswordParams('newpass12')),
      const Success<void>(null),
    );
  });

  test(
    'returns the failure and stays signed in when the update fails',
    () async {
      when(() => repository.updatePassword('newpass12'))
          .thenAnswer((_) async => const Err(AuthenticationFailure()));

      expect(
        await useCase(const ResetPasswordParams('newpass12')),
        const Err<void>(AuthenticationFailure()),
      );
      verifyNever(() => repository.signOut());
    },
  );
}
