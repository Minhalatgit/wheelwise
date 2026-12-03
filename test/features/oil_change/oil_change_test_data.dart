import 'package:wheelwise/features/oil_change/domain/entities/oil_change.dart';
import 'package:wheelwise/features/oil_change/domain/entities/oil_change_details.dart';
import 'package:wheelwise/features/oil_change/domain/entities/oil_change_overview.dart';
import 'package:wheelwise/features/oil_change/domain/entities/oil_reminder_settings.dart';
import 'package:wheelwise/features/oil_change/domain/entities/oil_reminder_texts.dart';

/// For `corolla` (v1): odometer 48,250 km, interval 3,000 km.
final lastChange = OilChange(
  id: 'o2',
  vehicleId: 'v1',
  date: DateTime(2026, 10, 12),
  odometerKm: 46000,
  cost: 7800,
  oilDescription: 'Shell Helix 5W-30',
);

final olderChange = OilChange(
  id: 'o1',
  vehicleId: 'v1',
  date: DateTime(2026, 8, 2),
  odometerKm: 43000,
  cost: 6900,
);

const settings = OilReminderSettings(
  kmReminder: true,
  notifyBeforeKm: 300,
  timeReminder: false,
  timeIntervalMonths: 3,
);

final overview = OilChangeOverview(
  history: [lastChange, olderChange],
  settings: settings,
);

const emptyOverview = OilChangeOverview(history: [], settings: settings);

final details = OilChangeDetails(
  vehicleId: 'v1',
  date: DateTime(2026, 12, 3),
  odometerKm: 48250,
  cost: 7800,
  oilDescription: 'Shell Helix 5W-30',
);

final class FakeTexts implements OilReminderTexts {
  const FakeTexts();

  @override
  String get channelName => 'channel';

  @override
  String title(String vehicleName) => 'title $vehicleName';

  @override
  String distanceBody(int kmLeft) => 'km $kmLeft';

  @override
  String timeBody(int months) => 'months $months';
}
