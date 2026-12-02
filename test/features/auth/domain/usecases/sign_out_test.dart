import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/auth/domain/usecases/sign_out.dart';

import '../../../../helpers/mocks/auth_mocks.dart';

void main() {
  late MockAuthRepository repository;
  late SignOut useCase;

  setUp(() {
    repository = MockAuthRepository();
    useCase = SignOut(repository);
  });

  test('signs out through the repository', () async {
    when(() => repository.signOut())
        .thenAnswer((_) async => const Success<void>(null));

    expect(await useCase(const NoParams()), const Success<void>(null));
    verify(() => repository.signOut()).called(1);
  });

  test('passes failures through', () async {
    when(() => repository.signOut())
        .thenAnswer((_) async => const Err(NetworkFailure()));

    expect(await useCase(const NoParams()), const Err<void>(NetworkFailure()));
  });
}
