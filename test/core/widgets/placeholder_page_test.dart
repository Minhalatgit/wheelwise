import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/widgets/placeholder_page.dart';

import '../../helpers/pump_app.dart';

void main() {
  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('shows the title and coming soon text ($name)', (tester) async {
      await tester.pumpApp(
        const PlaceholderPage(title: 'Garage'),
        theme: theme,
      );

      expect(find.text('Garage'), findsOneWidget);
      expect(find.text('This screen is coming soon.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
