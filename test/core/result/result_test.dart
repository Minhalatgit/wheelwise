import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';

void main() {
  group('Result', () {
    test('Success instances with equal data are equal', () {
      expect(const Success(1), const Success(1));
      expect(const Success(1), isNot(const Success(2)));
    });

    test('Err instances with equal failures are equal', () {
      expect(
        const Err<int>(ServerFailure('x')),
        const Err<int>(ServerFailure('x')),
      );
      expect(
        const Err<int>(ServerFailure()),
        isNot(const Err<int>(CacheFailure())),
      );
    });

    test('can be handled exhaustively with switch', () {
      String describe(Result<int> result) => switch (result) {
        Success(:final data) => 'success $data',
        Err(:final failure) => 'error ${failure.runtimeType}',
      };

      expect(describe(const Success(3)), 'success 3');
      expect(describe(const Err(NetworkFailure())), 'error NetworkFailure');
    });
  });
}
