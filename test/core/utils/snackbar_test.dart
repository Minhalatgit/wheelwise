import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/core/utils/snackbar.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('shows the message and replaces the current snackbar', (
    tester,
  ) async {
    await tester.pumpApp(
      Scaffold(
        body: Builder(
          builder: (context) => Column(
            children: [
              TextButton(
                onPressed: () => context.showAppSnackBar('First'),
                child: const Text('one'),
              ),
              TextButton(
                onPressed: () => context.showAppSnackBar('Second'),
                child: const Text('two'),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('one'));
    await tester.pump();
    expect(find.text('First'), findsOneWidget);

    await tester.tap(find.text('two'));
    await tester.pumpAndSettle();
    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsOneWidget);
  });
}
