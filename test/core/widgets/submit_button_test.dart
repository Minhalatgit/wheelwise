import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/core/widgets/submit_button.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('shows the label and calls onPressed', (tester) async {
    var pressed = 0;
    await tester.pumpApp(
      Scaffold(
        body: SubmitButton(
          label: 'Save',
          isLoading: false,
          onPressed: () => pressed++,
        ),
      ),
    );

    await tester.tap(find.text('Save'));
    expect(pressed, 1);
  });

  testWidgets('shows a spinner and ignores taps while loading', (tester) async {
    var pressed = 0;
    await tester.pumpApp(
      Scaffold(
        body: SubmitButton(
          label: 'Save',
          isLoading: true,
          onPressed: () => pressed++,
        ),
      ),
    );

    expect(find.text('Save'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    expect(pressed, 0);
  });
}
