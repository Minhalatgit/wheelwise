import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/features/auth/presentation/widgets/otp_code_field.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  late TextEditingController controller;

  setUp(() => controller = TextEditingController());
  tearDown(() => controller.dispose());

  testWidgets('keeps at most six digits and reports completion', (
    tester,
  ) async {
    var completed = 0;
    await tester.pumpApp(
      Scaffold(
        body: OtpCodeField(
          controller: controller,
          onCompleted: () => completed++,
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), '12a3');
    expect(controller.text, '123');
    expect(completed, 0);

    await tester.enterText(find.byType(TextFormField), '12345678');
    expect(controller.text, '123456');
    expect(completed, 1);
  });

  testWidgets('validates the length', (tester) async {
    final formKey = GlobalKey<FormState>();
    await tester.pumpApp(
      Scaffold(
        body: Form(
          key: formKey,
          child: OtpCodeField(controller: controller, onCompleted: () {}),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), '12345');
    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Enter the 6-digit code'), findsOneWidget);
  });
}
