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

/// The backend refused the request because too many were sent in a short
/// time (HTTP 429, e.g. too many auth emails). The user should wait and retry.
final class RateLimitFailure extends Failure {
  const RateLimitFailure([super.message]);
}

/// The requested resource does not exist.
final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message]);
}

/// The user is not allowed to perform the operation (e.g. blocked by RLS).
final class PermissionFailure extends Failure {
  const PermissionFailure([super.message]);
}

/// Why a business rule failed. Each value has its own localized message in
/// `core/utils/failure_message.dart`; add a value there and in the ARB file
/// together.
enum ValidationReason {
  /// Generic: the input is not acceptable.
  invalidInput,

  /// A reading is lower than the vehicle's last odometer reading. The
  /// failure's `limit` is that last reading in km.
  odometerBelowPrevious,

  /// A trip was started without any vehicle.
  noVehicle,

  /// The recording covers too little distance to be saved as a trip.
  tripTooShort,

  /// The user already has a vehicle with this registration number.
  duplicateRegistration,
}

/// Input failed a business rule checked in a use case.
final class ValidationFailure extends Failure {
  const ValidationFailure(this.reason, {this.limit, String? message})
    : super(message);

  final ValidationReason reason;

  /// The bound that was broken (e.g. the last odometer reading), used in the
  /// message. `null` when the reason needs no value.
  final num? limit;

  @override
  List<Object?> get props => [reason, limit, message];
}

/// Reading from or writing to local storage failed.
final class CacheFailure extends Failure {
  const CacheFailure([super.message]);
}

/// Anything that does not fit the failures above.
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message]);
}
