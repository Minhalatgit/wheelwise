import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/features/auth/presentation/widgets/password_field.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  late TextEditingController controller;
  late GlobalKey<FormState> formKey;

  setUp(() {
    controller = TextEditingController();
    formKey = GlobalKey<FormState>();
  });
  tearDown(() => controller.dispose());

  Future<void> pump(
    WidgetTester tester, {
    bool isNew = false,
    FormFieldValidator<String>? validator,
  }) => tester.pumpApp(
    Scaffold(
      body: Form(
        key: formKey,
        child: PasswordField(
          controller: controller,
          isNew: isNew,
          validator: validator,
        ),
      ),
    ),
  );

  Future<String?> errorFor(WidgetTester tester, String password) async {
    await tester.enterText(find.byType(TextFormField), password);
    formKey.currentState!.validate();
    await tester.pump();
    final error = tester
        .widget<InputDecorator>(find.byType(InputDecorator))
        .decoration
        .errorText;
    return error;
  }

  testWidgets('sign in: only requires something', (tester) async {
    await pump(tester);

    expect(await errorFor(tester, ''), 'Enter your password');
    expect(await errorFor(tester, 'abc'), isNull);
  });

  testWidgets('new password: needs at least 8 characters', (tester) async {
    await pump(tester, isNew: true);

    expect(await errorFor(tester, 'abcdefg'), 'Use at least 8 characters');
    expect(await errorFor(tester, 'abcdefgh'), isNull);
  });

  testWidgets('runs the extra validator last', (tester) async {
    await pump(
      tester,
      isNew: true,
      validator: (value) => value == 'abcdefgh' ? null : 'Mismatch',
    );

    expect(await errorFor(tester, 'short'), 'Use at least 8 characters');
    expect(await errorFor(tester, 'abcdefgi'), 'Mismatch');
    expect(await errorFor(tester, 'abcdefgh'), isNull);
  });

  testWidgets('shows and hides the password', (tester) async {
    await pump(tester);
    bool obscured() =>
        tester.widget<EditableText>(find.byType(EditableText)).obscureText;

    expect(obscured(), isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(obscured(), isFalse);
    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(obscured(), isTrue);
  });
}
