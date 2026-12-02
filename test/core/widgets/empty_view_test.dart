import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/widgets/empty_view.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('shows only the message when there is no action', (tester) async {
    await tester.pumpApp(const Scaffold(body: EmptyView(message: 'Nothing')));

    expect(find.text('Nothing'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('shows the action and calls it ($name)', (tester) async {
      var tapped = false;
      await tester.pumpApp(
        Scaffold(
          body: EmptyView(
            message: 'No vehicles',
            actionLabel: 'Add vehicle',
            onAction: () => tapped = true,
          ),
        ),
        theme: theme,
      );

      await tester.tap(find.text('Add vehicle'));
      expect(tapped, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
