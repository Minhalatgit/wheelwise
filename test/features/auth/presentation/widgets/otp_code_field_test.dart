import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinput/pinput.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/widgets/dismiss_keyboard.dart';
import 'package:wheelwise/features/auth/presentation/widgets/otp_code_field.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  late TextEditingController controller;
  late GlobalKey<FormState> formKey;
  late int completed;

  setUp(() {
    controller = TextEditingController();
    formKey = GlobalKey<FormState>();
    completed = 0;
  });
  tearDown(() => controller.dispose());

  Future<void> pump(WidgetTester tester, {ThemeData? theme}) async {
    await tester.pumpApp(
      Scaffold(
        body: Form(
          key: formKey,
          child: OtpCodeField(
            controller: controller,
            onCompleted: () => completed++,
          ),
        ),
      ),
      theme: theme,
    );
    await tester.pump();
  }

  final input = find.byType(EditableText);
  final boxes = find.descendant(
    of: find.byType(Pinput),
    matching: find.byType(AnimatedContainer),
  );

  /// The digits shown in the six boxes.
  List<String> shown(WidgetTester tester) => [
    for (var i = 0; i < OtpCodeField.length; i++)
      tester
          .widget<Text>(
            find.descendant(of: boxes.at(i), matching: find.byType(Text)),
          )
          .data!,
  ];

  BoxDecoration decoration(WidgetTester tester, int i) =>
      tester.widget<AnimatedContainer>(boxes.at(i)).decoration!
          as BoxDecoration;

  Color borderColor(WidgetTester tester, int i) =>
      (decoration(tester, i).border! as Border).top.color;

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('shows six boxes and highlights the next one ($name)', (
      tester,
    ) async {
      await pump(tester, theme: theme);

      await tester.enterText(input, '12');
      await tester.pumpAndSettle();

      expect(boxes, findsNWidgets(OtpCodeField.length));
      expect(
        decoration(tester, 0).color,
        theme.colorScheme.surfaceContainerLow,
      );
      expect(shown(tester), ['1', '2', '', '', '', '']);
      expect(borderColor(tester, 2), theme.colorScheme.primary);
      expect(borderColor(tester, 3), theme.colorScheme.outline);
      expect(tester.takeException(), isNull);
    });

    testWidgets('marks every box when the code is incomplete ($name)', (
      tester,
    ) async {
      await pump(tester, theme: theme);
      await tester.enterText(input, '12345');

      expect(formKey.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();

      expect(find.text('Enter the 6-digit code'), findsOneWidget);
      for (var i = 0; i < OtpCodeField.length; i++) {
        expect(borderColor(tester, i), theme.colorScheme.error);
      }
    });
  }

  testWidgets('is focused at once, with a number keyboard and autofill', (
    tester,
  ) async {
    await pump(tester);

    final field = tester.widget<EditableText>(input);
    expect(tester.testTextInput.isVisible, isTrue);
    expect(field.keyboardType, TextInputType.number);
    expect(field.textInputAction, TextInputAction.done);
    expect(field.autofillHints, [AutofillHints.oneTimeCode]);
    expect(find.bySemanticsLabel(RegExp('6-digit code')), findsOneWidget);
  });

  testWidgets('keeps at most six digits and reports completion', (
    tester,
  ) async {
    await pump(tester);

    await tester.enterText(input, '12a3');
    expect(controller.text, '123');
    expect(completed, 0);

    await tester.enterText(input, '12345678');
    expect(controller.text, '123456');
    expect(completed, 1);
  });

  testWidgets('removes the last digit on backspace', (tester) async {
    await pump(tester);
    await tester.enterText(input, '123');

    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '12',
        selection: TextSelection.collapsed(offset: 2),
      ),
    );
    await tester.pumpAndSettle();

    expect(controller.text, '12');
    expect(shown(tester), ['1', '2', '', '', '', '']);
  });

  testWidgets('keeps the cursor after the last digit', (tester) async {
    await pump(tester);
    await tester.enterText(input, '123');

    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '123',
        selection: TextSelection.collapsed(offset: 1),
      ),
    );
    await tester.pump();

    expect(controller.selection, const TextSelection.collapsed(offset: 3));
  });

  testWidgets('pastes a code from the long-press menu', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => switch (call.method) {
        'Clipboard.getData' => {'text': '123 456'},
        'Clipboard.hasStrings' => {'value': true},
        _ => null,
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pump(tester);

    await tester.longPress(find.byType(Pinput));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paste'));
    await tester.pumpAndSettle();

    expect(shown(tester), ['1', '2', '3', '4', '5', '6']);
    expect(completed, 1);
  });

  testWidgets('reports completion from the keyboard action and closes it', (
    tester,
  ) async {
    await pump(tester);

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(completed, 1);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('keeps the keyboard open after the sixth digit', (tester) async {
    await pump(tester);

    await tester.enterText(input, '123456');
    await tester.pump();

    expect(completed, 1);
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('a tap on the boxes does not close the keyboard', (tester) async {
    await tester.pumpApp(
      DismissKeyboard(
        child: Scaffold(
          body: SingleChildScrollView(
            child: OtpCodeField(controller: controller, onCompleted: () {}),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byType(Pinput));
    await tester.pumpAndSettle();

    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('fits a narrow screen with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpApp(
      Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: OtpCodeField(controller: controller, onCompleted: () {}),
        ),
      ),
    );

    await tester.enterText(input, '123456');
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
