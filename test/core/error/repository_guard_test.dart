import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/error/repository_guard.dart';
import 'package:wheelwise/core/result/result.dart';

void main() {
  test('returns Success with the value', () async {
    final result = await guardResult(() async => 42);

    expect(result, isA<Success<int>>().having((s) => s.data, 'data', 42));
  });

  test('maps an AppException to its Failure', () async {
    final result = await guardResult<int>(
      () async => throw const NetworkException('offline'),
    );

    expect(
      result,
      isA<Err<int>>().having(
        (e) => e.failure,
        'failure',
        const NetworkFailure('offline'),
      ),
    );
  });

  test('maps any other Exception to UnexpectedFailure', () async {
    final result = await guardResult<int>(
      () async => throw const FormatException('bad'),
    );

    expect(
      result,
      isA<Err<int>>().having(
        (e) => e.failure,
        'failure',
        isA<UnexpectedFailure>(),
      ),
    );
  });

  test('does not catch Errors (bugs)', () {
    expect(
      () => guardResult<int>(() async => throw StateError('bug')),
      throwsStateError,
    );
  });
}
