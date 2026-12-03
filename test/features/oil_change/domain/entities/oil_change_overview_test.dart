import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/oil_change/domain/entities/oil_change.dart';
import 'package:wheelwise/features/oil_change/domain/entities/oil_change_overview.dart';
import 'package:wheelwise/features/oil_change/domain/entities/oil_reminder_settings.dart';

import '../../oil_change_test_data.dart';

void main() {
  test('derives next due and km left from the latest change', () {
    expect(overview.nextDueKm(3000), 49000);
    expect(overview.kmLeft(odometerKm: 48250, intervalKm: 3000), 750);
    expect(overview.kmLeft(odometerKm: 49100, intervalKm: 3000), -100);
  });

  test('is due soon from the notify distance on', () {
    expect(overview.isDueSoon(odometerKm: 48699, intervalKm: 3000), isFalse);
    expect(overview.isDueSoon(odometerKm: 48700, intervalKm: 3000), isTrue);
  });

  test('has no countdown without an oil change', () {
    expect(emptyOverview.nextDueKm(3000), isNull);
    expect(emptyOverview.kmLeft(odometerKm: 1, intervalKm: 3000), isNull);
    expect(emptyOverview.isDueSoon(odometerKm: 1, intervalKm: 3000), isFalse);
    expect(emptyOverview.timeDueDate, isNull);
  });

  test('time due date adds months, clamped to the end of the month', () {
    expect(overview.timeDueDate, DateTime(2027, 1, 12));
    final endOfNovember = OilChangeOverview(
      history: [
        OilChange(
          id: 'x',
          vehicleId: 'v1',
          date: DateTime(2026, 11, 30),
          odometerKm: 1,
          cost: 0,
        ),
      ],
      settings: const OilReminderSettings(
        kmReminder: true,
        notifyBeforeKm: 300,
        timeReminder: true,
        timeIntervalMonths: 3,
      ),
    );
    expect(endOfNovember.timeDueDate, DateTime(2027, 2, 28));
  });
}
