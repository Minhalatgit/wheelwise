import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'exceptions.dart';

/// Postgres error raised when RLS rejects a row.
const _rlsViolationCode = '42501';

/// PostgREST error for `.single()` when no row matched.
const _noRowsCode = 'PGRST116';

/// HTTP status for rate limits (e.g. too many auth emails).
const _tooManyRequestsStatus = '429';

/// Runs a Supabase call and rethrows Supabase's exceptions as the app's own
/// [AppException]s. Every remote data source method wraps its call in this.
///
/// | Caught | Thrown |
/// |---|---|
/// | network failures, [AuthRetryableFetchException] | [NetworkException] |
/// | [AuthException] 429 (rate limit) | [RateLimitException] |
/// | any other [AuthException] | [AuthenticationException] |
/// | [PostgrestException] `42501` (RLS) | [PermissionException] |
/// | [PostgrestException] `PGRST116` (no row) | [NotFoundException] |
/// | other [PostgrestException] | [ServerException] |
/// | [StorageException] 401/403, 404, 429, other | [PermissionException], [NotFoundException], [RateLimitException], [ServerException] |
/// | [FunctionsFetchException] (Edge Function not reached) | [NetworkException] |
/// | [FunctionException] 401, 403, 404, 429, other | [AuthenticationException], [PermissionException], [NotFoundException], [RateLimitException], [ServerException] |
///
/// Anything else is rethrown unchanged; the repository guard turns it into
/// an `UnexpectedFailure`.
Future<T> guardSupabase<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on AuthRetryableFetchException catch (e) {
    throw NetworkException(e.message);
  } on AuthException catch (e) {
    throw e.statusCode == _tooManyRequestsStatus
        ? RateLimitException(e.message)
        : AuthenticationException(e.message);
  } on PostgrestException catch (e) {
    throw switch (e.code) {
      _rlsViolationCode => PermissionException(e.message),
      _noRowsCode => NotFoundException(e.message),
      _ => ServerException(e.message),
    };
  } on StorageException catch (e) {
    throw switch (e.statusCode) {
      '401' || '403' => PermissionException(e.message),
      '404' => NotFoundException(e.message),
      _tooManyRequestsStatus => RateLimitException(e.message),
      _ => ServerException(e.message),
    };
  } on FunctionsFetchException catch (e) {
    throw NetworkException(e.toString());
  } on FunctionException catch (e) {
    throw switch (e.status) {
      401 => AuthenticationException(e.toString()),
      403 => PermissionException(e.toString()),
      404 => NotFoundException(e.toString()),
      429 => RateLimitException(e.toString()),
      _ => ServerException(e.toString()),
    };
  } on SocketException catch (e) {
    throw NetworkException(e.message);
  } on TimeoutException catch (e) {
    throw NetworkException(e.message);
  } on Exception catch (e) {
    if (_isHttpClientException(e)) throw NetworkException(e.toString());
    rethrow;
  }
}

/// `package:http`'s `ClientException` (thrown by PostgREST when the request
/// can't be sent) isn't exported by `supabase_flutter`, and `http` isn't an
/// approved direct dependency, so it is recognised by its `toString()` prefix,
/// which is a literal in that class and survives obfuscation.
bool _isHttpClientException(Exception e) =>
    e.toString().startsWith('ClientException');
