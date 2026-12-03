import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/auth/domain/usecases/sign_up.dart';

import '../../../../helpers/mocks/auth_mocks.dart';

void main() {
  late MockAuthRepository repository;
  late SignUp useCase;

  setUp(() {
    repository = MockAuthRepository();
    useCase = SignUp(repository);
    when(
      () => repository.signUp(
        fullName: any(named: 'fullName'),
        email: any(named: 'email'),
        phone: any(named: 'phone'),
        password: any(named: 'password'),
        acceptedTerms: any(named: 'acceptedTerms'),
      ),
    ).thenAnswer((_) async => const Success<void>(null));
  });

  SignUpParams params({String? phone, bool acceptedTerms = true}) =>
      SignUpParams(
        fullName: ' Ali Raza ',
        email: ' ali@example.com ',
        phone: phone,
        password: 'secret12',
        acceptedTerms: acceptedTerms,
      );

  test('creates the account with trimmed values', () async {
    expect(
      await useCase(params(phone: ' 0300 1234567 ')),
      const Success<void>(null),
    );
    verify(
      () => repository.signUp(
        fullName: 'Ali Raza',
        email: 'ali@example.com',
        phone: '0300 1234567',
        password: 'secret12',
        acceptedTerms: true,
      ),
    ).called(1);
  });

  test('sends no phone when it is blank or missing', () async {
    await useCase(params(phone: '   '));
    await useCase(params());

    verify(
      () => repository.signUp(
        fullName: 'Ali Raza',
        email: 'ali@example.com',
        phone: null,
        password: 'secret12',
        acceptedTerms: true,
      ),
    ).called(2);
  });

  test(
    'fails without calling the repository when terms are not accepted',
    () async {
      expect(
        await useCase(params(acceptedTerms: false)),
        const Err<void>(ValidationFailure(ValidationReason.invalidInput)),
      );
      verifyNever(
        () => repository.signUp(
          fullName: any(named: 'fullName'),
          email: any(named: 'email'),
          phone: any(named: 'phone'),
          password: any(named: 'password'),
          acceptedTerms: any(named: 'acceptedTerms'),
        ),
      );
    },
  );

  test('passes failures through', () async {
    when(
      () => repository.signUp(
        fullName: any(named: 'fullName'),
        email: any(named: 'email'),
        phone: any(named: 'phone'),
        password: any(named: 'password'),
        acceptedTerms: any(named: 'acceptedTerms'),
      ),
    ).thenAnswer((_) async => const Err(AuthenticationFailure()));

    expect(await useCase(params()), const Err<void>(AuthenticationFailure()));
  });
}
