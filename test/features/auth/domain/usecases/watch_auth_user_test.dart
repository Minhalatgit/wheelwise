import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/auth/domain/entities/auth_user.dart';
import 'package:wheelwise/features/auth/domain/usecases/watch_auth_user.dart';

import '../../../../helpers/mocks/auth_mocks.dart';

void main() {
  test('emits the repository stream', () {
    final repository = MockAuthRepository();
    const user = AuthUser(id: 'u1', email: 'ali@example.com');
    when(() => repository.watchAuthUser())
        .thenAnswer((_) => Stream.fromIterable([null, user]));

    expect(
      WatchAuthUser(repository)(const NoParams()),
      emitsInOrder([null, user, emitsDone]),
    );
  });
}
