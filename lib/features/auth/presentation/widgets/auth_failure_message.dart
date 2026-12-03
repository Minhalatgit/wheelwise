import '../../../../core/error/failures.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../l10n/gen/app_localizations.dart';

/// Auth screens read an [AuthenticationFailure] as "Supabase refused this
/// request" (wrong password, wrong code, email taken), which needs a message
/// about the action rather than the generic "session expired" text.
/// Every other failure uses its usual message.
extension AuthFailureMessage on Failure {
  String authMessage(AppLocalizations l10n, {required String rejected}) =>
      switch (this) {
        AuthenticationFailure() => rejected,
        _ => localizedMessage(l10n),
      };
}
