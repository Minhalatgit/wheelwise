import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/features/auth/presentation/widgets/auth_failure_message.dart';
import 'package:wheelwise/l10n/gen/app_localizations_en.dart';

void main() {
  final l10n = AppLocalizationsEn();

  test('uses the given text for AuthenticationFailure', () {
    expect(
      const AuthenticationFailure().authMessage(l10n, rejected: 'Nope'),
      'Nope',
    );
  });

  test('uses the usual message for other failures', () {
    expect(
      const NetworkFailure().authMessage(l10n, rejected: 'Nope'),
      l10n.errorNetwork,
    );
  });
}
