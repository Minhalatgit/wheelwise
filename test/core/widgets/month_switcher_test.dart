import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/core/widgets/month_switcher.dart';

import '../../helpers/pump_app.dart';

void main() {
  final current = DateTime(2026, 12, 15);

  Future<List<DateTime>> pump(WidgetTester tester, DateTime month) async {
    final changes = <DateTime>[];
    await tester.pumpApp(
      Scaffold(
        body: MonthSwitcher(
          month: month,
          currentMonth: current,
          onChanged: changes.add,
        ),
      ),
    );
    return changes;
  }

  testWidgets('shows the month and moves back, across a year', (tester) async {
    final changes = await pump(tester, DateTime(2026, 1, 20));

    expect(find.text('Jan 2026'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous month'));
    expect(changes, [DateTime(2025, 12)]);
  });

  testWidgets('moves forward when before the current month', (tester) async {
    final changes = await pump(tester, DateTime(2026, 11));

    await tester.tap(find.byTooltip('Next month'));
    expect(changes, [DateTime(2026, 12)]);
  });

  testWidgets('cannot move past the current month', (tester) async {
    final changes = await pump(tester, DateTime(2026, 12));

    final next = tester.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.chevron_right_rounded),
        matching: find.byType(IconButton),
      ),
    );
    expect(next.onPressed, isNull);
    expect(changes, isEmpty);
  });
}
