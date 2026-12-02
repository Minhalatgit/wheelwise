import 'package:equatable/equatable.dart';

/// A failure returned by repositories and use cases inside a `Result`.
///
/// This class is `sealed`, so **every** subclass must be declared in this
/// file; Dart does not allow subclassing a sealed class from another library.
/// [message] is a developer-facing detail for logs, never shown to users.
/// The presentation layer maps each failure type to a localized message.
sealed class Failure extends Equatable {
  const Failure([this.message]);

  final String? message;

  @override
  List<Object?> get props => [message];
}

/// The backend returned an error.
final class ServerFailure extends Failure {
  const ServerFailure([super.message]);
}

/// The device could not reach the backend.
final class NetworkFailure extends Failure {
  const NetworkFailure([super.message]);
}

/// The user is not signed in, or their credentials or session are invalid.
final class AuthenticationFailure extends Failure {
  const AuthenticationFailure([super.message]);
}

/// The requested resource does not exist.
final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message]);
}

/// The user is not allowed to perform the operation (e.g. blocked by RLS).
final class PermissionFailure extends Failure {
  const PermissionFailure([super.message]);
}

/// Input failed a business rule.
final class ValidationFailure extends Failure {
  const ValidationFailure([super.message]);
}

/// Reading from or writing to local storage failed.
final class CacheFailure extends Failure {
  const CacheFailure([super.message]);
}

/// Anything that does not fit the failures above.
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message]);
}
