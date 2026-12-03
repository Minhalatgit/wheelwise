import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/account/domain/usecases/delete_account.dart';

import '../../../../helpers/mocks/account_mocks.dart';

void main() {
  late MockAccountRepository repository;
  late DeleteAccount deleteAccount;

  setUp(() {
    repository = MockAccountRepository();
    deleteAccount = DeleteAccount(repository);
  });

  test('deletes the account through the repository', () async {
    when(() => repository.deleteAccount())
        .thenAnswer((_) async => const Success(null));

    expect(await deleteAccount(const NoParams()), const Success<void>(null));
    verify(() => repository.deleteAccount()).called(1);
  });

  test('returns the repository failure', () async {
    when(() => repository.deleteAccount())
        .thenAnswer((_) async => const Err(NetworkFailure()));

    expect(
      await deleteAccount(const NoParams()),
      const Err<void>(NetworkFailure()),
    );
  });
}
