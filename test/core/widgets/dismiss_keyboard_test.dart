import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/widgets/dismiss_keyboard.dart';

void main() {
  late int pressed;

  setUp(() => pressed = 0);

  Future<void> pump(WidgetTester tester, {ThemeData? theme}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? AppTheme.light,
        builder: (_, child) => DismissKeyboard(child: child!),
        home: Scaffold(
          body: Column(
            children: [
              const TextField(key: Key('first')),
              const TextField(key: Key('second')),
              const Text('plain text'),
              TextButton(
                onPressed: () => pressed++,
                child: const Text('button'),
              ),
              const Expanded(child: SizedBox.expand()),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('first')));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
  }

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('closes the keyboard on a tap on empty space ($name)', (
      tester,
    ) async {
      await pump(tester, theme: theme);

      await tester.tapAt(const Offset(400, 500));
      await tester.pump();

      expect(tester.testTextInput.isVisible, isFalse);
    });
  }

  testWidgets('closes the keyboard on a tap on plain text', (tester) async {
    await pump(tester);

    await tester.tap(find.text('plain text'));
    await tester.pump();

    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('keeps the keyboard when another field is tapped', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.byKey(const Key('second')));
    await tester.pump();

    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('leaves taps on buttons to the button', (tester) async {
    await pump(tester);

    await tester.tap(find.text('button'));
    await tester.pump();

    expect(pressed, 1);
  });
}
