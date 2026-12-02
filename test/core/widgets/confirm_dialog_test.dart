import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/core/widgets/confirm_dialog.dart';

import '../../helpers/pump_app.dart';

void main() {
  /// Opens the dialog; [onResult] receives what `showConfirmDialog` returned.
  Future<void> openDialog(
    WidgetTester tester,
    void Function(bool) onResult,
  ) async {
    await tester.pumpApp(
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => onResult(
              await showConfirmDialog(
                context,
                title: 'Delete vehicle?',
                message: 'This removes all its entries.',
                confirmLabel: 'Delete',
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('returns true when confirmed', (tester) async {
    bool? result;
    await openDialog(tester, (value) => result = value);

    expect(find.text('Delete vehicle?'), findsOneWidget);
    expect(find.text('This removes all its entries.'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('returns false when cancelled', (tester) async {
    bool? result;
    await openDialog(tester, (value) => result = value);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('returns false when dismissed', (tester) async {
    bool? result;
    await openDialog(tester, (value) => result = value);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });
}
