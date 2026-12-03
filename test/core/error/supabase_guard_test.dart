import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/supabase_guard.dart';

/// Stands in for `package:http`'s `ClientException`, which isn't importable
/// here; the guard recognises it by its `toString()`.
class _FakeClientException implements Exception {
  @override
  String toString() => 'ClientException: Connection refused';
}

void main() {
  Future<void> expectThrows(Object thrown, TypeMatcher<AppException> matcher) {
    return expectLater(
      guardSupabase<void>(() async => throw thrown),
      throwsA(matcher),
    );
  }

  test('returns the value when the call succeeds', () async {
    expect(await guardSupabase(() async => 'ok'), 'ok');
  });

  group('auth', () {
    test('retryable fetch failure → NetworkException', () {
      return expectThrows(
        AuthRetryableFetchException(),
        isA<NetworkException>(),
      );
    });

    test('rate limit (429) → RateLimitException', () {
      return expectThrows(
        const AuthApiException('Too many requests', statusCode: '429'),
        isA<RateLimitException>(),
      );
    });

    test('other AuthException → AuthenticationException', () {
      return expectThrows(
        const AuthApiException('Invalid login credentials'),
        isA<AuthenticationException>(),
      );
    });
  });

  group('postgrest', () {
    test('RLS violation (42501) → PermissionException', () {
      return expectThrows(
        const PostgrestException(message: 'rls', code: '42501'),
        isA<PermissionException>(),
      );
    });

    test('no row for single() (PGRST116) → NotFoundException', () {
      return expectThrows(
        const PostgrestException(message: 'none', code: 'PGRST116'),
        isA<NotFoundException>(),
      );
    });

    test('anything else → ServerException', () {
      return expectThrows(
        const PostgrestException(message: 'check', code: '23514'),
        isA<ServerException>(),
      );
    });
  });

  group('storage', () {
    for (final (code, matcher) in [
      ('401', isA<PermissionException>()),
      ('403', isA<PermissionException>()),
      ('404', isA<NotFoundException>()),
      ('429', isA<RateLimitException>()),
      ('500', isA<ServerException>()),
    ]) {
      test('status $code', () {
        return expectThrows(StorageException('x', statusCode: code), matcher);
      });
    }
  });

  group('edge functions', () {
    test('request not sent → NetworkException', () {
      return expectThrows(
        const FunctionsFetchException(details: 'offline'),
        isA<NetworkException>(),
      );
    });

    for (final (status, matcher) in [
      (401, isA<AuthenticationException>()),
      (403, isA<PermissionException>()),
      (404, isA<NotFoundException>()),
      (429, isA<RateLimitException>()),
      (500, isA<ServerException>()),
    ]) {
      test('status $status', () {
        return expectThrows(FunctionsHttpException(status: status), matcher);
      });
    }

    test('relay error → ServerException', () {
      return expectThrows(
        const FunctionsRelayException(status: 502),
        isA<ServerException>(),
      );
    });
  });

  group('network', () {
    test('SocketException → NetworkException', () {
      return expectThrows(
        const SocketException('no route'),
        isA<NetworkException>(),
      );
    });

    test('TimeoutException → NetworkException', () {
      return expectThrows(TimeoutException('slow'), isA<NetworkException>());
    });

    test('http ClientException → NetworkException', () {
      return expectThrows(_FakeClientException(), isA<NetworkException>());
    });
  });

  test('rethrows unknown exceptions unchanged', () {
    expect(
      guardSupabase<void>(() async => throw const FormatException('bad')),
      throwsA(isA<FormatException>()),
    );
  });
}
