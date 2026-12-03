import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/features/auth/presentation/widgets/email_field.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  testWidgets('requires a valid email and drops spaces', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final formKey = GlobalKey<FormState>();
    await tester.pumpApp(
      Scaffold(
        body: Form(
          key: formKey,
          child: EmailField(controller: controller),
        ),
      ),
    );

    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Enter your email'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'ali@example');
    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Enter a valid email address'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), ' ali@example.com ');
    expect(controller.text, 'ali@example.com');
    expect(formKey.currentState!.validate(), isTrue);
  });
}
