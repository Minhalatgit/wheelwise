import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/core/error/exception_mapper.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';

void main() {
  test('every AppException maps to its Failure, keeping the message', () {
    final expected = <AppException, Failure>{
      const ServerException('a'): const ServerFailure('a'),
      const NetworkException('b'): const NetworkFailure('b'),
      const AuthenticationException('c'): const AuthenticationFailure('c'),
      const NotFoundException('d'): const NotFoundFailure('d'),
      const RateLimitException('r'): const RateLimitFailure('r'),
      const PermissionException('e'): const PermissionFailure('e'),
      const DuplicateRegistrationException('g'): const ValidationFailure(
        ValidationReason.duplicateRegistration,
        message: 'g',
      ),
      const CacheException('f'): const CacheFailure('f'),
    };

    for (final MapEntry(key: exception, value: failure) in expected.entries) {
      expect(exception.toFailure(), failure, reason: '$exception');
    }
  });
}
