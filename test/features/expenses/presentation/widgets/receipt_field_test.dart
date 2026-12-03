import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/features/expenses/presentation/widgets/receipt_field.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    for (final url in [null, 'https://example.invalid/receipt.jpg']) {
      testWidgets('shows a placeholder for url $url ($name)', (tester) async {
        await tester.pumpApp(
          Scaffold(
            body: ReceiptField(
              newReceipt: null,
              hasStoredReceipt: true,
              storedUrl: url,
              onPick: () {},
              onRemove: () {},
            ),
          ),
          theme: theme,
        );
        await tester.pumpAndSettle();

        // Tests have no network, so the image falls back too.
        expect(find.byIcon(Icons.receipt_long_outlined), findsOneWidget);
        expect(find.text('Change photo'), findsOneWidget);
      });
    }
  }
}
