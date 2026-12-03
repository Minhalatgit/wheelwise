import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/auth/domain/usecases/sign_out.dart';

import '../../../../helpers/mocks/auth_mocks.dart';
import '../../../../helpers/mocks/push_mocks.dart';

void main() {
  late MockAuthRepository repository;
  late MockPushRepository push;
  late SignOut useCase;

  setUp(() {
    repository = MockAuthRepository();
    push = MockPushRepository();
    useCase = SignOut(repository, push);
    when(() => push.unregisterDevice())
        .thenAnswer((_) async => const Success<void>(null));
  });

  test('signs out through the repository', () async {
    when(() => repository.signOut())
        .thenAnswer((_) async => const Success<void>(null));

    expect(await useCase(const NoParams()), const Success<void>(null));
    verifyInOrder([() => push.unregisterDevice(), () => repository.signOut()]);
  });

  test('signs out even if the device cannot be unregistered', () async {
    when(() => push.unregisterDevice())
        .thenAnswer((_) async => const Err(NetworkFailure()));
    when(() => repository.signOut())
        .thenAnswer((_) async => const Success<void>(null));

    expect(await useCase(const NoParams()), const Success<void>(null));
  });

  test('passes failures through', () async {
    when(() => repository.signOut())
        .thenAnswer((_) async => const Err(NetworkFailure()));

    expect(await useCase(const NoParams()), const Err<void>(NetworkFailure()));
  });
}
