import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/features/auth/presentation/widgets/resend_code_button.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required VoidCallback onResend,
    bool isLoading = false,
  }) => tester.pumpApp(
    Scaffold(
      body: ResendCodeButton(
        onResend: onResend,
        isLoading: isLoading,
        cooldown: const Duration(seconds: 3),
      ),
    ),
  );

  TextButton button(WidgetTester tester) =>
      tester.widget<TextButton>(find.byType(TextButton));

  testWidgets('counts down, then allows resending', (tester) async {
    var resent = 0;
    await pump(tester, onResend: () => resent++);

    expect(find.text('Resend code in 3s'), findsOneWidget);
    expect(button(tester).onPressed, isNull);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Resend code in 2s'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Resend code'), findsOneWidget);

    await tester.tap(find.text('Resend code'));
    await tester.pump();
    expect(resent, 1);
    expect(find.text('Resend code in 3s'), findsOneWidget);
  });

  testWidgets('is disabled while loading', (tester) async {
    await pump(tester, onResend: () {}, isLoading: true);
    await tester.pump(const Duration(seconds: 3));

    expect(find.text('Resend code'), findsOneWidget);
    expect(button(tester).onPressed, isNull);
  });
}
