import '../../l10n/gen/app_localizations.dart';
import '../error/failures.dart';

/// Maps a [Failure] to a user-facing, localized message. The only place a
/// failure becomes text.
extension FailureMessage on Failure {
  String localizedMessage(AppLocalizations l10n) => switch (this) {
    ServerFailure() => l10n.errorServer,
    NetworkFailure() => l10n.errorNetwork,
    AuthenticationFailure() => l10n.errorAuthentication,
    RateLimitFailure() => l10n.errorRateLimited,
    NotFoundFailure() => l10n.errorNotFound,
    PermissionFailure() => l10n.errorPermission,
    ValidationFailure(:final reason, :final limit) => switch (reason) {
      ValidationReason.invalidInput => l10n.errorValidation,
      ValidationReason.odometerBelowPrevious => l10n.errorOdometerBelowPrevious(
        limit?.round() ?? 0,
      ),
      ValidationReason.noVehicle => l10n.errorNoVehicle,
      ValidationReason.tripTooShort => l10n.errorTripTooShort,
      ValidationReason.duplicateRegistration => l10n.errorDuplicateRegistration,
    },
    CacheFailure() => l10n.errorCache,
    UnexpectedFailure() => l10n.errorUnexpected,
  };
}
