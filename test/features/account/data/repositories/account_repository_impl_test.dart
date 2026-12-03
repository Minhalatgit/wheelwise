import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/account/data/repositories/account_repository_impl.dart';

import '../../../../helpers/mocks/account_mocks.dart';

void main() {
  late MockAccountRemoteDataSource remote;
  late AccountRepositoryImpl repository;

  setUp(() {
    remote = MockAccountRemoteDataSource();
    repository = AccountRepositoryImpl(remote);
  });

  test('success → Success', () async {
    when(() => remote.deleteAccount()).thenAnswer((_) async {});

    expect(await repository.deleteAccount(), const Success<void>(null));
    verify(() => remote.deleteAccount()).called(1);
  });

  for (final (exception, failure) in [
    (const NetworkException(), const NetworkFailure()),
    (const AuthenticationException(), const AuthenticationFailure()),
    (const RateLimitException(), const RateLimitFailure()),
    (const PermissionException(), const PermissionFailure()),
    (const NotFoundException(), const NotFoundFailure()),
    (const ServerException(), const ServerFailure()),
  ]) {
    test('${exception.runtimeType} → ${failure.runtimeType}', () async {
      when(() => remote.deleteAccount()).thenThrow(exception);

      expect(await repository.deleteAccount(), Err<void>(failure));
    });
  }
}
