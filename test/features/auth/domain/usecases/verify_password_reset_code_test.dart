import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/auth/domain/usecases/verify_password_reset_code.dart';

import '../../../../helpers/mocks/auth_mocks.dart';

void main() {
  late MockAuthRepository repository;
  late VerifyPasswordResetCode useCase;

  setUp(() {
    repository = MockAuthRepository();
    useCase = VerifyPasswordResetCode(repository);
  });

  test('verifies the trimmed reset code for the trimmed email', () async {
    when(
      () => repository.verifyPasswordResetCode(
        email: 'ali@example.com',
        code: '123456',
      ),
    ).thenAnswer((_) async => const Success<void>(null));

    expect(
      await useCase(
        const VerifyPasswordResetCodeParams(
          email: ' ali@example.com ',
          code: ' 123456 ',
        ),
      ),
      const Success<void>(null),
    );
    verify(
      () => repository.verifyPasswordResetCode(
        email: 'ali@example.com',
        code: '123456',
      ),
    ).called(1);
  });

  test('passes failures through', () async {
    when(
      () => repository.verifyPasswordResetCode(
        email: 'ali@example.com',
        code: '123456',
      ),
    ).thenAnswer((_) async => const Err(NetworkFailure()));

    expect(
      await useCase(
        const VerifyPasswordResetCodeParams(
          email: ' ali@example.com ',
          code: ' 123456 ',
        ),
      ),
      const Err<void>(NetworkFailure()),
    );
  });
}
