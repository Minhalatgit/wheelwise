import '../../l10n/gen/app_localizations.dart';
import '../error/failures.dart';

/// Maps a [Failure] to a user-facing, localized message.
extension FailureMessage on Failure {
  String localizedMessage(AppLocalizations l10n) => switch (this) {
    ServerFailure() => l10n.errorServer,
    NetworkFailure() => l10n.errorNetwork,
    AuthenticationFailure() => l10n.errorAuthentication,
    NotFoundFailure() => l10n.errorNotFound,
    PermissionFailure() => l10n.errorPermission,
    ValidationFailure() => l10n.errorValidation,
    CacheFailure() => l10n.errorCache,
    UnexpectedFailure() => l10n.errorUnexpected,
  };
}
