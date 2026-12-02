import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/widgets/error_view.dart';

import '../../helpers/pump_app.dart';

void main() {
  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('shows the localized message and Retry ($name)', (
      tester,
    ) async {
      var retried = 0;
      await tester.pumpApp(
        Scaffold(
          body: ErrorView(
            failure: const ServerFailure(),
            onRetry: () => retried++,
          ),
        ),
        theme: theme,
      );

      expect(
        find.text('Something went wrong on our side. Please try again.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Retry'));
      expect(retried, 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('uses the no-connection icon for NetworkFailure', (tester) async {
    await tester.pumpApp(
      Scaffold(
        body: ErrorView(failure: const NetworkFailure(), onRetry: () {}),
      ),
    );

    expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );
  });
}
