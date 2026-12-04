import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Whether the text input inside [field] has the focus.
bool hasFocus(WidgetTester tester, Finder field) => tester
    .widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    )
    .focusNode
    .hasFocus;

/// Focuses [field], then presses the keyboard's [action] button.
Future<void> pressKeyboardAction(
  WidgetTester tester,
  Finder field,
  TextInputAction action,
) async {
  await tester.ensureVisible(field);
  await tester.showKeyboard(field);
  await tester.testTextInput.receiveAction(action);
  await tester.pump();
}
