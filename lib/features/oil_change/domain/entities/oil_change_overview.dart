import 'package:equatable/equatable.dart';

import 'oil_change.dart';
import 'oil_reminder_settings.dart';

/// A vehicle's oil change history and reminder settings, with the values
/// derived from them. Nothing derived is stored.
final class OilChangeOverview extends Equatable {
  const OilChangeOverview({required this.history, required this.settings});

  /// Newest first (date, then when it was logged).
  final List<OilChange> history;
  final OilReminderSettings settings;

  OilChange? get last => history.firstOrNull;

  /// The odometer reading the next change is due at; `null` until an oil
  /// change is logged.
  int? nextDueKm(int intervalKm) {
    final change = last;
    return change == null ? null : change.odometerKm + intervalKm;
  }

  /// Km to go (zero or negative once due); `null` without an oil change.
  int? kmLeft({required int odometerKm, required int intervalKm}) {
    final due = nextDueKm(intervalKm);
    return due == null ? null : due - odometerKm;
  }

  bool isDueSoon({required int odometerKm, required int intervalKm}) {
    final left = kmLeft(odometerKm: odometerKm, intervalKm: intervalKm);
    return left != null && left <= settings.notifyBeforeKm;
  }

  /// When the time-based reminder is for: the last change plus the interval,
  /// on the last day of that month when the day doesn't exist in it.
  DateTime? get timeDueDate {
    final date = last?.date;
    if (date == null) return null;
    final month = date.month + settings.timeIntervalMonths;
    final lastDay = DateTime(date.year, month + 1, 0).day;
    return DateTime(date.year, month, date.day > lastDay ? lastDay : date.day);
  }

  @override
  List<Object?> get props => [history, settings];
}
