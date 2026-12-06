/// Exceptions thrown inside the data layer only.
///
/// Data sources throw these; repository implementations catch them and
/// return the matching `Failure`. They must never reach the domain or
/// presentation layers.
///
/// Names must not shadow types exported by `supabase_flutter`
/// (`AuthException`, `PostgrestException`, `StorageException`,
/// `FunctionException`).
sealed class AppException implements Exception {
  const AppException([this.message]);

  final String? message;

  @override
  String toString() => '$runtimeType(${message ?? ''})';
}

/// The backend returned an error.
final class ServerException extends AppException {
  const ServerException([super.message]);
}

/// The device could not reach the backend.
final class NetworkException extends AppException {
  const NetworkException([super.message]);
}

/// Authentication failed or the session is invalid.
final class AuthenticationException extends AppException {
  const AuthenticationException([super.message]);
}

/// The backend rejected the request as too frequent (HTTP 429).
final class RateLimitException extends AppException {
  const RateLimitException([super.message]);
}

/// The requested resource does not exist.
final class NotFoundException extends AppException {
  const NotFoundException([super.message]);
}

/// The operation is not permitted (e.g. blocked by RLS).
final class PermissionException extends AppException {
  const PermissionException([super.message]);
}

/// A vehicle with the same registration number (ignoring case and
/// punctuation) already exists for this user.
final class DuplicateRegistrationException extends AppException {
  const DuplicateRegistrationException([super.message]);
}

/// Reading from or writing to local storage failed.
final class CacheException extends AppException {
  const CacheException([super.message]);
}
