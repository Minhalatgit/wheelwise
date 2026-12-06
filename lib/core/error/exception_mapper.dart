import 'exceptions.dart';
import 'failures.dart';

/// Maps a data-layer [AppException] to the matching [Failure].
extension AppExceptionToFailure on AppException {
  Failure toFailure() => switch (this) {
    ServerException(:final message) => ServerFailure(message),
    NetworkException(:final message) => NetworkFailure(message),
    AuthenticationException(:final message) => AuthenticationFailure(message),
    RateLimitException(:final message) => RateLimitFailure(message),
    NotFoundException(:final message) => NotFoundFailure(message),
    PermissionException(:final message) => PermissionFailure(message),
    DuplicateRegistrationException(:final message) => ValidationFailure(
      ValidationReason.duplicateRegistration,
      message: message,
    ),
    CacheException(:final message) => CacheFailure(message),
  };
}
