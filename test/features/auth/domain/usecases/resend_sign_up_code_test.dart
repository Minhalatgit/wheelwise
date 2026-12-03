import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/auth/domain/usecases/resend_sign_up_code.dart';

import '../../../../helpers/mocks/auth_mocks.dart';

void main() {
  late MockAuthRepository repository;
  late ResendSignUpCode useCase;

  setUp(() {
    repository = MockAuthRepository();
    useCase = ResendSignUpCode(repository);
  });

  test('resends the code to the trimmed email', () async {
    when(() => repository.resendSignUpCode('ali@example.com'))
        .thenAnswer((_) async => const Success<void>(null));

    expect(
      await useCase(const ResendSignUpCodeParams(' ali@example.com ')),
      const Success<void>(null),
    );
    verify(() => repository.resendSignUpCode('ali@example.com')).called(1);
  });

  test('passes failures through', () async {
    when(() => repository.resendSignUpCode('ali@example.com'))
        .thenAnswer((_) async => const Err(NetworkFailure()));

    expect(
      await useCase(const ResendSignUpCodeParams(' ali@example.com ')),
      const Err<void>(NetworkFailure()),
    );
  });
}
