import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/utils/failure_message.dart';
import 'package:wheelwise/l10n/gen/app_localizations_en.dart';

void main() {
  final l10n = AppLocalizationsEn();

  test('every Failure maps to its localized message', () {
    final expected = <Failure, String>{
      const ServerFailure(): l10n.errorServer,
      const NetworkFailure(): l10n.errorNetwork,
      const AuthenticationFailure(): l10n.errorAuthentication,
      const NotFoundFailure(): l10n.errorNotFound,
      const RateLimitFailure(): l10n.errorRateLimited,
      const PermissionFailure(): l10n.errorPermission,
      const ValidationFailure(ValidationReason.invalidInput):
          l10n.errorValidation,
      const CacheFailure(): l10n.errorCache,
      const UnexpectedFailure(): l10n.errorUnexpected,
    };

    for (final MapEntry(key: failure, value: message) in expected.entries) {
      expect(failure.localizedMessage(l10n), message, reason: '$failure');
    }
  });

  test('odometerBelowPrevious includes the formatted limit', () {
    const failure = ValidationFailure(
      ValidationReason.odometerBelowPrevious,
      limit: 12340,
    );

    expect(
      failure.localizedMessage(l10n),
      "Odometer can't be lower than the last reading (12,340 km).",
    );
  });

  test('duplicateRegistration has its own message', () {
    expect(
      const ValidationFailure(ValidationReason.duplicateRegistration)
          .localizedMessage(l10n),
      'You already have a vehicle with this registration number',
    );
  });

  test('ValidationFailure equality includes reason and limit', () {
    expect(
      const ValidationFailure(ValidationReason.invalidInput),
      isNot(const ValidationFailure(ValidationReason.odometerBelowPrevious)),
    );
    expect(
      const ValidationFailure(ValidationReason.odometerBelowPrevious, limit: 1),
      isNot(
        const ValidationFailure(
          ValidationReason.odometerBelowPrevious,
          limit: 2,
        ),
      ),
    );
  });
}
