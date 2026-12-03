import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/auth/domain/usecases/send_password_reset_code.dart';

import '../../../../helpers/mocks/auth_mocks.dart';

void main() {
  late MockAuthRepository repository;
  late SendPasswordResetCode useCase;

  setUp(() {
    repository = MockAuthRepository();
    useCase = SendPasswordResetCode(repository);
  });

  test('sends the reset code to the trimmed email', () async {
    when(() => repository.sendPasswordResetCode('ali@example.com'))
        .thenAnswer((_) async => const Success<void>(null));

    expect(
      await useCase(const SendPasswordResetCodeParams(' ali@example.com ')),
      const Success<void>(null),
    );
    verify(() => repository.sendPasswordResetCode('ali@example.com')).called(1);
  });

  test('passes failures through', () async {
    when(() => repository.sendPasswordResetCode('ali@example.com'))
        .thenAnswer((_) async => const Err(NetworkFailure()));

    expect(
      await useCase(const SendPasswordResetCodeParams(' ali@example.com ')),
      const Err<void>(NetworkFailure()),
    );
  });
}
